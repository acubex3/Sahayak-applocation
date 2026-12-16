package com.sahayak.booking.service;

import com.sahayak.booking.client.PaymentConfigClient;
import com.sahayak.booking.client.PaymentConfigClient.PaymentSettings;
import com.sahayak.booking.client.RazorpayClient;
import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingPaymentStatus;
import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.domain.PaymentOrder;
import com.sahayak.booking.repository.BookingRepository;
import com.sahayak.booking.repository.PartnerLinkRepository;
import com.sahayak.booking.repository.PaymentOrderRepository;
import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.web.dto.PaymentDtos.CreateOrderRequest;
import com.sahayak.booking.web.dto.PaymentDtos.PaymentDto;
import com.sahayak.booking.web.dto.PaymentDtos.VerifyRequest;
import com.sahayak.common.error.ApiException;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.util.List;
import java.util.UUID;

@Service
public class PaymentService {
    private static final double COMMISSION_RATE = 0.10;

    private final PaymentOrderRepository orders;
    private final BookingRepository bookings;
    private final PartnerLinkRepository partnerLinks;
    private final PaymentConfigClient paymentConfig;
    private final RazorpayClient razorpay;
    private final SubscriptionPlanService subscriptionPlans;
    private final PartnerAccessService partnerAccess;
    private final Clock clock;

    public PaymentService(PaymentOrderRepository orders, BookingRepository bookings,
                          PartnerLinkRepository partnerLinks, PaymentConfigClient paymentConfig,
                          RazorpayClient razorpay, SubscriptionPlanService subscriptionPlans,
                          PartnerAccessService partnerAccess, Clock clock) {
        this.orders = orders;
        this.bookings = bookings;
        this.partnerLinks = partnerLinks;
        this.paymentConfig = paymentConfig;
        this.razorpay = razorpay;
        this.subscriptionPlans = subscriptionPlans;
        this.partnerAccess = partnerAccess;
        this.clock = clock;
    }

    public PaymentDto createOrder(AuthUser user, String idempotencyKey, CreateOrderRequest request) {
        if (idempotencyKey == null || !idempotencyKey.matches("[A-Za-z0-9._:-]{1,128}")) {
            throw ApiException.badRequest("A valid Idempotency-Key header is required");
        }
        PaymentSettings config = requireOnlineRazorpay();
        PaymentOrder.Purpose purpose = PaymentOrder.Purpose.valueOf(request.purpose());
        var existing = orders.findByUserIdAndIdempotencyKey(user.id(), idempotencyKey);
        if (existing.isPresent()) {
            PaymentOrder order = existing.get();
            if (order.getPurpose() != purpose || !java.util.Objects.equals(order.getReferenceId(), request.referenceId())) {
                throw ApiException.conflict("Idempotency key was already used for a different payment");
            }
            if (order.getGatewayOrderId() == null) {
                return ensureGatewayOrder(order, config, true);
            }
            return PaymentDto.from(order);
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
                    : PaymentDto.from(pendingOrder);
        }

        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), user.id(), idempotencyKey, purpose,
                referenceId, amount, "RAZORPAY", clock.instant());
        try {
            orders.saveAndFlush(order);
        } catch (DataIntegrityViolationException ex) {
            throw ApiException.conflict("A payment order already exists for this request");
        }
        return ensureGatewayOrder(order, config, false);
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
        return PaymentDto.from(orders.saveAndFlush(order));
    }

    private PaymentOrder findPendingOrder(AuthUser user, PaymentOrder.Purpose purpose, String referenceId) {
        List<PaymentOrder> pending = purpose == PaymentOrder.Purpose.COMMISSION_SETTLEMENT
                ? orders.findByUserIdAndPurposeAndStatus(user.id(), purpose, PaymentOrder.Status.CREATED)
                : orders.findByUserIdAndPurposeAndStatusAndReferenceId(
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
            return PaymentDto.from(order);
        }
        PaymentSettings config = paymentConfig.get();
        if (!"RAZORPAY".equalsIgnoreCase(order.getGateway())
                || config.keySecret() == null || config.keySecret().isBlank()) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Payment verification is unavailable");
        }
        if (order.getGatewayOrderId() == null || !RazorpaySignatureVerifier.matches(
                config.keySecret(), order.getGatewayOrderId(), request.paymentId(), request.signature())) {
            throw ApiException.unauthorized("Payment signature could not be verified");
        }
        if (order.getPurpose() == PaymentOrder.Purpose.SUBSCRIPTION) {
            if (!user.isPartner()) {
                throw new ApiException(HttpStatus.FORBIDDEN, "Only partners can activate subscriptions");
            }
            partnerAccess.grantPaidSubscription(user.id(), order.getReferenceId(), order.getId(),
                    subscriptionPlans.durationDays(order.getReferenceId()));
        } else if (order.getPurpose() == PaymentOrder.Purpose.BOOKING) {
            Booking booking = bookings.findForUpdate(UUID.fromString(order.getReferenceId()))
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
            booking.setPaymentStatus(BookingPaymentStatus.PAID);
        }
        order.markPaid(request.paymentId(), clock.instant());
        return PaymentDto.from(order);
    }

    @Transactional(readOnly = true)
    public List<PaymentDto> history(AuthUser user) {
        return orders.findByUserIdOrderByCreatedAtDesc(user.id()).stream().map(PaymentDto::from).toList();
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
        return config;
    }

    private void validatePurposeAccess(AuthUser user, PaymentOrder.Purpose purpose) {
        if (purpose == PaymentOrder.Purpose.BOOKING && !user.isCustomer()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only customers can pay for bookings");
        }
        if (purpose == PaymentOrder.Purpose.COMMISSION_SETTLEMENT && !user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only partners can settle commissions");
        }
        if (purpose == PaymentOrder.Purpose.SUBSCRIPTION && !user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only partners can purchase subscriptions");
        }
    }

    private int amountFor(AuthUser user, PaymentOrder.Purpose purpose, String referenceId) {
        if (purpose == PaymentOrder.Purpose.SUBSCRIPTION) {
            return subscriptionPlans.requirePublished(referenceId).price();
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
        return commissionDue(user);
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
