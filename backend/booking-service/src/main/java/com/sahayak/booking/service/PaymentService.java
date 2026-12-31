package com.sahayak.booking.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.booking.client.PaymentConfigClient;
import com.sahayak.booking.client.PaymentConfigClient.PaymentSettings;
import com.sahayak.booking.client.RazorpayClient;
import com.sahayak.booking.client.RazorpayClient.PaymentVerification;
import com.sahayak.booking.client.RazorpayClient.RefundResponse;
import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.domain.BookingPaymentStatus;
import com.sahayak.booking.domain.PaymentOrder;
import com.sahayak.booking.repository.BookingRepository;
import com.sahayak.booking.repository.PartnerLinkRepository;
import com.sahayak.booking.repository.PaymentOrderRepository;
import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.web.dto.PaymentDtos.CreateOrderRequest;
import com.sahayak.booking.web.dto.PaymentDtos.AdminPaymentDto;
import com.sahayak.booking.web.dto.PaymentDtos.PaymentDto;
import com.sahayak.booking.web.dto.PaymentDtos.VerifyRequest;
import com.sahayak.common.error.ApiException;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.time.Clock;
import java.util.List;
import java.util.UUID;

@Service
public class PaymentService {
    private static final double COMMISSION_RATE = 0.10;
    private static final Logger log = LoggerFactory.getLogger(PaymentService.class);

    private final PaymentOrderRepository orders;
    private final BookingRepository bookings;
    private final PartnerLinkRepository partnerLinks;
    private final PaymentConfigClient paymentConfig;
    private final RazorpayClient razorpay;
    private final SubscriptionPlanService subscriptionPlans;
    private final LiveWorkSubscriptionPlanService liveWorkSubscriptionPlans;
    private final PartnerAccessService partnerAccess;
    private final UserAccessService userAccess;
    private final Clock clock;
    private final ObjectMapper objectMapper;

    public PaymentService(PaymentOrderRepository orders, BookingRepository bookings,
                          PartnerLinkRepository partnerLinks, PaymentConfigClient paymentConfig,
                          RazorpayClient razorpay, SubscriptionPlanService subscriptionPlans,
                          LiveWorkSubscriptionPlanService liveWorkSubscriptionPlans,
                          PartnerAccessService partnerAccess, UserAccessService userAccess,
                          Clock clock, ObjectMapper objectMapper) {
        this.orders = orders;
        this.bookings = bookings;
        this.partnerLinks = partnerLinks;
        this.paymentConfig = paymentConfig;
        this.razorpay = razorpay;
        this.subscriptionPlans = subscriptionPlans;
        this.liveWorkSubscriptionPlans = liveWorkSubscriptionPlans;
        this.partnerAccess = partnerAccess;
        this.userAccess = userAccess;
        this.clock = clock;
        this.objectMapper = objectMapper;
    }

    public PaymentDto createOrder(AuthUser user, String idempotencyKey, CreateOrderRequest request) {
        if (idempotencyKey == null || !idempotencyKey.matches("[A-Za-z0-9._:-]{1,128}")) {
            throw ApiException.badRequest("A valid Idempotency-Key header is required");
        }
        PaymentOrder.Purpose purpose = PaymentOrder.Purpose.valueOf(request.purpose());
        PaymentSettings config = requireOnlineRazorpay();
        var existing = orders.findByUserIdAndIdempotencyKey(user.id(), idempotencyKey);
        if (existing.isPresent()) {
            PaymentOrder order = existing.get();
            if (order.getPurpose() != purpose || !java.util.Objects.equals(order.getReferenceId(), request.referenceId())) {
                throw ApiException.conflict("Idempotency key was already used for a different payment");
            }
            if (order.getGatewayOrderId() == null) {
                return ensureGatewayOrder(order, config, true);
            }
            return PaymentDto.from(order, config.keyId());
        }
        validatePurposeAccess(user, purpose);
        int amount = amountFor(user, purpose, request.referenceId());
        if (amount <= 0 || amount > 500_000) {
            throw ApiException.badRequest("No payable balance is available");
        }
        String referenceId = request.referenceId();
        PaymentOrder pendingOrder = findPendingOrder(user, purpose, referenceId);
        if (pendingOrder != null) {
            if (pendingOrder.getAmountInr() != amount) {
                throw ApiException.conflict("A payment order is already pending for a different amount");
            }
            return pendingOrder.getGatewayOrderId() == null
                    ? ensureGatewayOrder(pendingOrder, config, true)
                    : PaymentDto.from(pendingOrder, config.keyId());
        }
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), user.id(), idempotencyKey, purpose,
                referenceId, amount, "RAZORPAY", clock.instant());
        try {
            orders.saveAndFlush(order);
        } catch (DataIntegrityViolationException ex) {
            throw ApiException.conflict("A payment order already exists for this request");
        }
        log.info("Razorpay order preparation started: orderId={}", order.getId());
        return ensureGatewayOrder(order, config, false);
    }

    @Transactional
    public PaymentDto cancelOrder(AuthUser user, UUID orderId) {
        PaymentOrder order = orders.findForUpdate(orderId, user.id())
                .orElseThrow(() -> ApiException.notFound("Payment order not found"));
        if (order.getStatus() == PaymentOrder.Status.CANCELLED) {
            return PaymentDto.from(order);
        }
        if (order.getStatus() != PaymentOrder.Status.CREATED) {
            throw ApiException.conflict("Only a pending payment order can be cancelled");
        }
        if (order.getGatewayOrderId() != null) {
            PaymentSettings config = paymentConfig.get();
            if (config == null || config.keyId() == null || config.keyId().isBlank()
                    || config.keySecret() == null || config.keySecret().isBlank()) {
                throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                        "Payment cancellation is unavailable because gateway credentials are not configured");
            }
            requireMatchingKeyMode(config);
            if (razorpay.hasActivePayments(config.keyId(), config.keySecret(),
                    order.getGatewayOrderId(), order.getAmountInr())) {
                throw ApiException.conflict(
                        "A payment is still processing. Wait for its status to update before cancelling it");
            }
        }
        order.cancel();
        return PaymentDto.from(order);
    }

    private PaymentDto ensureGatewayOrder(PaymentOrder order, PaymentSettings config, boolean recoverFirst) {
        String receipt = order.getId().toString();
        String gatewayOrderId = null;
        if (recoverFirst) {
            gatewayOrderId = razorpay.findOrderByReceipt(
                    config.keyId(), config.keySecret(), order.getAmountInr(), receipt).orElse(null);
        }
        if (gatewayOrderId == null) {
            try {
                gatewayOrderId = razorpay.createOrder(config.keyId(), config.keySecret(),
                        order.getAmountInr(), receipt);
            } catch (ApiException createFailure) {
                gatewayOrderId = razorpay.findOrderByReceipt(
                        config.keyId(), config.keySecret(), order.getAmountInr(), receipt)
                        .orElseThrow(() -> createFailure);
            }
        }
        order.attachGatewayOrder(gatewayOrderId);
        return PaymentDto.from(orders.saveAndFlush(order), config.keyId());
    }

    private PaymentOrder findPendingOrder(AuthUser user, PaymentOrder.Purpose purpose, String referenceId) {
        List<PaymentOrder> pending = orders.findByUserIdAndPurposeAndStatusAndReferenceId(
                user.id(), purpose, PaymentOrder.Status.CREATED, referenceId);
        if (pending.size() > 1) {
            throw ApiException.conflict("Multiple payment orders are already pending for this item");
        }
        return pending.isEmpty() ? null : pending.get(0);
    }

    @Transactional
    public PaymentDto verify(AuthUser user, VerifyRequest request) {
        UUID localOrderId;
        try {
            localOrderId = UUID.fromString(request.orderId());
        } catch (IllegalArgumentException ex) {
            throw ApiException.badRequest("Invalid payment order");
        }
        PaymentOrder order = orders.findForUpdate(localOrderId, user.id())
                .orElseThrow(() -> ApiException.notFound("Payment order not found"));
        if (order.getStatus() == PaymentOrder.Status.PAID) {
            if (!request.paymentId().equals(order.getGatewayPaymentId())) {
                throw ApiException.conflict("Payment order has already been completed");
            }
            return PaymentDto.from(order, paymentConfig.get().keyId());
        }
        if (order.getStatus() == PaymentOrder.Status.CANCELLED) {
            PaymentSettings config = paymentConfig.get();
            if (!"RAZORPAY".equalsIgnoreCase(order.getGateway())
                    || config == null || config.keyId() == null || config.keyId().isBlank()
                    || config.keySecret() == null || config.keySecret().isBlank()
                    || order.getGatewayOrderId() == null
                    || !RazorpaySignatureVerifier.matches(config.keySecret(), order.getGatewayOrderId(),
                    request.paymentId(), request.signature())) {
                throw ApiException.badRequest("Payment signature could not be verified");
            }
            requireMatchingKeyMode(config);
            PaymentVerification verification = razorpay.verifyPayment(config.keyId(), config.keySecret(),
                    request.paymentId(), order.getGatewayOrderId(), order.getAmountInr());
            if (verification == PaymentVerification.CONFIRMED) {
                order.markPaid(request.paymentId(), clock.instant());
                requestRefund(order, config);
            }
            return PaymentDto.from(order, config.keyId());
        }
        if (order.getStatus() == PaymentOrder.Status.FAILED) {
            return PaymentDto.from(order, paymentConfig.get().keyId());
        }
        if (order.getStatus() == PaymentOrder.Status.REFUND_PENDING
                || order.getStatus() == PaymentOrder.Status.REFUNDED
                || order.getStatus() == PaymentOrder.Status.REFUND_FAILED) {
            return PaymentDto.from(order, paymentConfig.get().keyId());
        }
        PaymentSettings config = paymentConfig.get();
        if (!"RAZORPAY".equalsIgnoreCase(order.getGateway())
                || config.keyId() == null || config.keyId().isBlank()
                || config.keySecret() == null || config.keySecret().isBlank()) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Payment verification is unavailable");
        }
        requireMatchingKeyMode(config);
        if (order.getGatewayOrderId() == null || !RazorpaySignatureVerifier.matches(
                config.keySecret(), order.getGatewayOrderId(), request.paymentId(), request.signature())) {
            order.markFailed("Payment signature could not be verified");
            log.warn("Razorpay signature verification failed: orderId={}", order.getId());
            return PaymentDto.from(order, config.keyId());
        }
        log.info("Razorpay signature received: orderId={}", order.getId());
        PaymentVerification verification = razorpay.verifyPayment(
                config.keyId(), config.keySecret(), request.paymentId(),
                order.getGatewayOrderId(), order.getAmountInr());
        if (verification == PaymentVerification.PENDING) {
            log.info("Razorpay verification pending: orderId={}", order.getId());
            return PaymentDto.from(order, config.keyId());
        }
        if (verification == PaymentVerification.FAILED) {
            order.markFailed("Payment provider did not confirm the expected amount and status");
            log.warn("Razorpay payment verification failed: orderId={}", order.getId());
            return PaymentDto.from(order, config.keyId());
        }
        if (order.getPurpose() == PaymentOrder.Purpose.SUBSCRIPTION) {
            if (!user.isPartner()) {
                throw new ApiException(HttpStatus.FORBIDDEN, "Only partners can activate subscriptions");
            }
            partnerAccess.grantPaidSubscription(user.id(), order.getReferenceId(), order.getId(),
                    subscriptionPlans.durationDays(order.getReferenceId()));
        } else if (order.getPurpose() == PaymentOrder.Purpose.LIVE_WORK_POST_SUBSCRIPTION) {
            userAccess.grantPaidLiveWorkSubscription(user.id(), UserAccessService.LIVE_WORK_POST,
                    order.getReferenceId(), order.getId(),
                    liveWorkSubscriptionPlans.durationDays(order.getReferenceId()));
        } else if (order.getPurpose() == PaymentOrder.Purpose.LIVE_WORK_ACCEPT_SUBSCRIPTION) {
            userAccess.grantPaidLiveWorkSubscription(user.id(), UserAccessService.LIVE_WORK_ACCEPT,
                    order.getReferenceId(), order.getId(),
                    liveWorkSubscriptionPlans.durationDays(order.getReferenceId()));
        } else if (order.getPurpose() == PaymentOrder.Purpose.BOOKING) {
            Booking booking = bookings.findForUpdate(UUID.fromString(order.getReferenceId()))
                    .orElseThrow(() -> ApiException.notFound("Booking not found"));
            if (!booking.getCustomerId().equals(user.id())) {
                throw new ApiException(HttpStatus.FORBIDDEN, "Booking does not belong to this customer");
            }
            if (booking.getStatus() == BookingStatus.CANCELLED || booking.getStatus() == BookingStatus.DECLINED) {
                order.markPaid(request.paymentId(), clock.instant());
                requestRefund(order, booking, config);
                return PaymentDto.from(order, config.keyId());
            }
            if (booking.getPaymentStatus() != BookingPaymentStatus.PAYMENT_REQUIRED) {
                throw ApiException.conflict("Online payment is not required for this booking");
            }
            booking.setPaymentStatus(BookingPaymentStatus.PAID);
        }
        order.markPaid(request.paymentId(), clock.instant());
        log.info("Razorpay payment verified: orderId={}", order.getId());
        return PaymentDto.from(order);
    }

    @Transactional
    public void handleWebhook(String payload, String signature) {
        PaymentSettings config = paymentConfig.get();
        if (!RazorpaySignatureVerifier.matchesWebhook(config.webhookSecret(), payload, signature)) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "Invalid payment webhook signature");
        }

        JsonNode event;
        try {
            event = objectMapper.readTree(payload);
        } catch (IOException ex) {
            throw ApiException.badRequest("Invalid payment webhook payload");
        }
        String eventType = text(event, "event");
        if ("refund.processed".equals(eventType) || "refund.failed".equals(eventType)) {
            updateRefundFromWebhook(event, eventType);
            return;
        }
        if (!"payment.captured".equals(eventType) && !"payment.failed".equals(eventType)) {
            return;
        }

        JsonNode entity = event.path("payload").path("payment").path("entity");
        String paymentId = text(entity, "id");
        String gatewayOrderId = text(entity, "order_id");
        String currency = text(entity, "currency");
        long amountPaise = entity.path("amount").asLong(-1);
        if (paymentId == null || gatewayOrderId == null || currency == null || amountPaise < 0) {
            throw ApiException.badRequest("Payment webhook is missing required payment details");
        }

        PaymentOrder order = orders.findByGatewayOrderIdForUpdate(gatewayOrderId).orElse(null);
        if (order == null) {
            log.warn("Razorpay webhook received for unknown orderId={}", gatewayOrderId);
            return;
        }
        if ("payment.failed".equals(eventType)) {
            if (order.getStatus() == PaymentOrder.Status.CREATED) {
                order.markFailed("Razorpay reported payment failure");
                log.warn("Razorpay webhook marked payment failed: orderId={}", order.getId());
            }
            return;
        }
        if (order.getStatus() == PaymentOrder.Status.CANCELLED) {
            if (!"INR".equals(currency)
                    || amountPaise != Math.multiplyExact((long) order.getAmountInr(), 100L)) {
                order.markFailed("Razorpay webhook payment amount or currency did not match the order");
                log.warn("Razorpay webhook payment mismatch: orderId={}", order.getId());
                return;
            }
            order.markPaid(paymentId, clock.instant());
            requestRefund(order, config);
            log.info("Late payment for cancelled order refunded: orderId={}", order.getId());
            return;
        }
        if (order.getStatus() != PaymentOrder.Status.CREATED) {
            return;
        }
        if (!"INR".equals(currency) || amountPaise != Math.multiplyExact((long) order.getAmountInr(), 100L)) {
            order.markFailed("Razorpay webhook payment amount or currency did not match the order");
            log.warn("Razorpay webhook payment mismatch: orderId={}", order.getId());
            return;
        }

        if (order.getPurpose() == PaymentOrder.Purpose.SUBSCRIPTION) {
            partnerAccess.grantPaidSubscription(order.getUserId(), order.getReferenceId(), order.getId(),
                    subscriptionPlans.durationDays(order.getReferenceId()));
        } else if (order.getPurpose() == PaymentOrder.Purpose.LIVE_WORK_POST_SUBSCRIPTION) {
            userAccess.grantPaidLiveWorkSubscription(order.getUserId(), UserAccessService.LIVE_WORK_POST,
                    order.getReferenceId(), order.getId(),
                    liveWorkSubscriptionPlans.durationDays(order.getReferenceId()));
        } else if (order.getPurpose() == PaymentOrder.Purpose.LIVE_WORK_ACCEPT_SUBSCRIPTION) {
            userAccess.grantPaidLiveWorkSubscription(order.getUserId(), UserAccessService.LIVE_WORK_ACCEPT,
                    order.getReferenceId(), order.getId(),
                    liveWorkSubscriptionPlans.durationDays(order.getReferenceId()));
        } else if (order.getPurpose() == PaymentOrder.Purpose.BOOKING) {
            Booking booking = bookings.findForUpdate(UUID.fromString(order.getReferenceId()))
                    .orElseThrow(() -> ApiException.notFound("Booking not found"));
            if (!booking.getCustomerId().equals(order.getUserId())) {
                order.markFailed("Booking is no longer eligible for payment");
                log.warn("Razorpay webhook could not apply payment: orderId={}", order.getId());
                return;
            }
            if (booking.getStatus() == BookingStatus.CANCELLED
                    || booking.getStatus() == BookingStatus.DECLINED) {
                order.markPaid(paymentId, clock.instant());
                requestRefund(order, booking, config);
                log.info("Late payment for cancelled booking refunded: orderId={}", order.getId());
                return;
            }
            if (booking.getPaymentStatus() != BookingPaymentStatus.PAYMENT_REQUIRED) {
                order.markFailed("Booking is no longer eligible for payment");
                log.warn("Razorpay webhook could not apply payment: orderId={}", order.getId());
                return;
            }
            booking.setPaymentStatus(BookingPaymentStatus.PAID);
        }
        order.markPaid(paymentId, clock.instant());
        log.info("Razorpay webhook payment verified: orderId={}", order.getId());
    }

    @Transactional
    public boolean refundBookingPayment(UUID bookingId) {
        List<PaymentOrder> relatedOrders = orders.findByPurposeAndReferenceIdForUpdate(
                PaymentOrder.Purpose.BOOKING, bookingId.toString());
        List<PaymentOrder> refundableOrders = relatedOrders.stream()
                .filter(order -> order.getStatus() == PaymentOrder.Status.PAID
                        || order.getStatus() == PaymentOrder.Status.REFUND_PENDING
                        || order.getStatus() == PaymentOrder.Status.REFUNDED
                        || order.getStatus() == PaymentOrder.Status.REFUND_FAILED)
                .toList();
        if (refundableOrders.isEmpty()) {
            return false;
        }
        if (refundableOrders.size() != 1) {
            throw ApiException.conflict("Multiple payments are attached to this booking; support review is required");
        }

        PaymentOrder order = refundableOrders.get(0);
        Booking booking = bookings.findForUpdate(bookingId)
                .orElseThrow(() -> ApiException.notFound("Booking not found"));
        if (order.getStatus() == PaymentOrder.Status.REFUNDED) {
            booking.setPaymentStatus(BookingPaymentStatus.REFUNDED);
            return true;
        }
        if (order.getStatus() == PaymentOrder.Status.REFUND_PENDING) {
            booking.setPaymentStatus(BookingPaymentStatus.REFUND_PENDING);
            return true;
        }
        if (order.getStatus() == PaymentOrder.Status.REFUND_FAILED) {
            booking.setPaymentStatus(BookingPaymentStatus.REFUND_FAILED);
            throw new ApiException(HttpStatus.BAD_GATEWAY,
                    "The previous refund failed; contact support before cancelling this booking");
        }

        requestRefund(order, booking, paymentConfig.get());
        return true;
    }

    private void requestRefund(PaymentOrder order, Booking booking, PaymentSettings config) {
        if (!"RAZORPAY".equalsIgnoreCase(order.getGateway())
                || order.getGatewayPaymentId() == null || order.getGatewayPaymentId().isBlank()
                || config.keyId() == null || config.keyId().isBlank()
                || config.keySecret() == null || config.keySecret().isBlank()) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Booking refund is unavailable because payment credentials are not configured");
        }
        requireMatchingKeyMode(config);
        RefundResponse refund = razorpay.refundPayment(config.keyId(), config.keySecret(),
                order.getGatewayPaymentId(), order.getAmountInr(),
                order.getId().toString(), order.getId().toString());
        if ("failed".equalsIgnoreCase(refund.status())) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Razorpay could not issue the booking refund");
        }
        order.markRefund(refund.id(), refund.status());
        booking.setPaymentStatus(order.getStatus() == PaymentOrder.Status.REFUNDED
                ? BookingPaymentStatus.REFUNDED : BookingPaymentStatus.REFUND_PENDING);
        log.info("Razorpay booking refund requested: orderId={} refundId={} status={}",
                order.getId(), refund.id(), refund.status());
    }

    private void requestRefund(PaymentOrder order, PaymentSettings config) {
        if (!"RAZORPAY".equalsIgnoreCase(order.getGateway())
                || order.getGatewayPaymentId() == null || order.getGatewayPaymentId().isBlank()
                || config.keyId() == null || config.keyId().isBlank()
                || config.keySecret() == null || config.keySecret().isBlank()) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Payment refund is unavailable because gateway credentials are not configured");
        }
        requireMatchingKeyMode(config);
        RefundResponse refund = razorpay.refundPayment(config.keyId(), config.keySecret(),
                order.getGatewayPaymentId(), order.getAmountInr(),
                order.getId().toString(), order.getId().toString());
        if ("failed".equalsIgnoreCase(refund.status())) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Razorpay could not issue the payment refund");
        }
        order.markRefund(refund.id(), refund.status());
        log.info("Razorpay payment refund requested: orderId={} refundId={} status={}",
                order.getId(), refund.id(), refund.status());
    }

    private void updateRefundFromWebhook(JsonNode event, String eventType) {
        JsonNode entity = event.path("payload").path("refund").path("entity");
        String refundId = text(entity, "id");
        String paymentId = text(entity, "payment_id");
        String providerStatus = text(entity, "status");
        long amountPaise = entity.path("amount").asLong(-1);
        if (refundId == null || paymentId == null || amountPaise < 0) {
            throw ApiException.badRequest("Refund webhook is missing required refund details");
        }
        String normalizedStatus = "refund.failed".equals(eventType) ? "failed" : providerStatus;
        if (normalizedStatus == null
                || !java.util.Set.of("processed", "pending", "failed").contains(
                        normalizedStatus.toLowerCase(java.util.Locale.ROOT))) {
            throw ApiException.badRequest("Refund webhook has an invalid refund status");
        }
        PaymentOrder order = orders.findByGatewayRefundIdForUpdate(refundId).orElse(null);
        if (order == null) {
            log.warn("Razorpay refund webhook received for unknown refundId={}", refundId);
            return;
        }
        if (!paymentId.equals(order.getGatewayPaymentId())
                || amountPaise != Math.multiplyExact((long) order.getAmountInr(), 100L)) {
            throw ApiException.badRequest("Refund webhook amount or payment did not match the booking");
        }
        order.markRefund(refundId, normalizedStatus);
        if (order.getPurpose() == PaymentOrder.Purpose.BOOKING) {
            bookings.findForUpdate(UUID.fromString(order.getReferenceId())).ifPresent(booking ->
                    booking.setPaymentStatus(order.getStatus() == PaymentOrder.Status.REFUNDED
                            ? BookingPaymentStatus.REFUNDED : BookingPaymentStatus.REFUND_FAILED));
        }
    }

    private static String text(JsonNode node, String field) {
        JsonNode value = node.path(field);
        return value.isTextual() && !value.asText().isBlank() ? value.asText() : null;
    }

    @Transactional(readOnly = true)
    public List<PaymentDto> history(AuthUser user) {
        return orders.findByUserIdOrderByCreatedAtDesc(user.id()).stream().map(PaymentDto::from).toList();
    }

    @Transactional(readOnly = true)
    public List<AdminPaymentDto> adminHistory() {
        return orders.findAllByOrderByCreatedAtDesc(PageRequest.of(0, 500)).stream()
                .map(AdminPaymentDto::from).toList();
    }

    private PaymentSettings requireOnlineRazorpay() {
        PaymentSettings config = paymentConfig.get();
        if (!config.enabled() || !"ONLINE".equalsIgnoreCase(config.mode())) {
            throw new ApiException(HttpStatus.CONFLICT, "Online payment is not required in the current payment mode");
        }
        if (!"RAZORPAY".equalsIgnoreCase(config.gateway())) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Configured payment provider is not supported");
        }
        if (config.keyId() == null || config.keyId().isBlank()
                || config.keySecret() == null || config.keySecret().isBlank()) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Online payments are not configured");
        }
        requireMatchingKeyMode(config);
        return config;
    }

    private void requireMatchingKeyMode(PaymentSettings config) {
        String expectedPrefix = config.testMode() ? "rzp_test_" : "rzp_live_";
        if (!config.keyId().startsWith(expectedPrefix)) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, config.testMode()
                    ? "Test Mode requires a Razorpay test Key ID"
                    : "Live Mode requires a Razorpay live Key ID");
        }
    }

    private void validatePurposeAccess(AuthUser user, PaymentOrder.Purpose purpose) {
        if (purpose == PaymentOrder.Purpose.BOOKING && !user.isCustomer()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only customers can pay for bookings");
        }
        if (purpose == PaymentOrder.Purpose.BOOKING_PLATFORM_FEE && !user.isCustomer()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only customers can pay booking platform charges");
        }
        if (purpose == PaymentOrder.Purpose.COMMISSION_SETTLEMENT && !user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only partners can settle commissions");
        }
        if (purpose == PaymentOrder.Purpose.SUBSCRIPTION && !user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only partners can purchase subscriptions");
        }
        if (purpose == PaymentOrder.Purpose.LIVE_WORK_POST_SUBSCRIPTION
                && !user.isCustomer() && !user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only customers and partners can post Live Work");
        }
        if (purpose == PaymentOrder.Purpose.LIVE_WORK_ACCEPT_SUBSCRIPTION
                && !user.isCustomer() && !user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only customers and partners can accept Live Work");
        }
    }

    private int amountFor(AuthUser user, PaymentOrder.Purpose purpose, String referenceId) {
        if (purpose == PaymentOrder.Purpose.SUBSCRIPTION) {
            return subscriptionPlans.requirePublished(referenceId).price();
        }
        if (purpose == PaymentOrder.Purpose.LIVE_WORK_POST_SUBSCRIPTION) {
            return liveWorkSubscriptionPlans.requirePublished("POST", referenceId).price();
        }
        if (purpose == PaymentOrder.Purpose.LIVE_WORK_ACCEPT_SUBSCRIPTION) {
            return liveWorkSubscriptionPlans.requirePublished("ACCEPT", referenceId).price();
        }
        if (purpose == PaymentOrder.Purpose.BOOKING) {
            UUID bookingId;
            try {
                bookingId = UUID.fromString(referenceId);
            } catch (RuntimeException ex) {
                throw ApiException.badRequest("A valid booking reference is required");
            }
            Booking booking = bookings.findById(bookingId)
                    .orElseThrow(() -> ApiException.notFound("Booking not found"));
            if (!booking.getCustomerId().equals(user.id())) {
                throw new ApiException(HttpStatus.FORBIDDEN, "Booking does not belong to this customer");
            }
            if (booking.getStatus() == BookingStatus.CANCELLED || booking.getStatus() == BookingStatus.DECLINED) {
                throw ApiException.conflict("This booking is no longer payable");
            }
            if (booking.getPaymentStatus() != BookingPaymentStatus.PAYMENT_REQUIRED) {
                throw ApiException.conflict("Online payment is not required for this booking");
            }
            return booking.getCompletionSubmittedAt() == null
                    ? booking.getBaseAmount() : Math.toIntExact(booking.completionTotal());
        }
        if (purpose == PaymentOrder.Purpose.BOOKING_PLATFORM_FEE) {
            Integer charge = paymentConfig.get().bookingPlatformChargePublished();
            if (charge == null || charge <= 0) {
                throw ApiException.conflict("Booking platform charge is not published");
            }
            return charge;
        }
        return commissionDue(user);
    }

    @Transactional(readOnly = true)
    public boolean hasUnusedPlatformFeeCredit(AuthUser user) {
        if (!user.isCustomer()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only customers can use booking platform charges");
        }
        Integer charge = paymentConfig.get().bookingPlatformChargePublished();
        if (charge == null || charge <= 0) {
            return false;
        }
        return orders.findByUserIdAndPurposeAndStatusAndAppliedAtIsNullOrderByCreatedAtAsc(
                        user.id(), PaymentOrder.Purpose.BOOKING_PLATFORM_FEE, PaymentOrder.Status.PAID).stream()
                .anyMatch(order -> order.getAmountInr() == charge);
    }

    @Transactional
    public void applyUnusedPlatformFeeCredit(AuthUser user, UUID bookingId) {
        Integer charge = paymentConfig.get().bookingPlatformChargePublished();
        if (charge == null || charge <= 0) {
            return;
        }
        if (!user.isCustomer()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only customers can use booking platform charges");
        }
        List<PaymentOrder> credits = orders.findUnusedPlatformFeeCreditsForUpdate(
                user.id(), PaymentOrder.Purpose.BOOKING_PLATFORM_FEE, PaymentOrder.Status.PAID, charge);
        if (credits.isEmpty()) {
            throw ApiException.conflict("Pay the published booking platform charge before creating a booking");
        }
        PaymentOrder credit = credits.get(0);
        credit.markApplied(bookingId, clock.instant());
        orders.save(credit);
    }

    private int commissionDue(AuthUser user) {
        String sahayakId = partnerLinks.findByUserId(user.id())
                .orElseThrow(() -> new ApiException(HttpStatus.FORBIDDEN, "Partner listing is unavailable"))
                .getSahayakId();
        List<Booking> completed = bookings.findBySahayakIdAndStatus(sahayakId, BookingStatus.COMPLETED);
        int due = 0;
        for (Booking booking : completed) {
            int amount = booking.getCompletionServiceAmount() == null
                    ? booking.getBaseAmount() : booking.getCompletionServiceAmount();
            amount += booking.getCompletionAdditionalCharges() == null ? 0 : booking.getCompletionAdditionalCharges();
            amount += booking.getMaterials().stream().mapToInt(line -> line.getAmount()).sum();
            due += Math.round((float) (amount * COMMISSION_RATE));
        }
        int settled = orders.findByUserIdAndPurposeAndStatus(user.id(), PaymentOrder.Purpose.COMMISSION_SETTLEMENT,
                        PaymentOrder.Status.PAID).stream()
                .mapToInt(PaymentOrder::getAmountInr).sum();
        return Math.max(0, due - settled);
    }

}
