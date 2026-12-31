package com.sahayak.booking.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.booking.client.PaymentConfigClient;
import com.sahayak.booking.client.RazorpayClient;
import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingPaymentStatus;
import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.domain.PartnerLink;
import com.sahayak.booking.domain.PaymentOrder;
import com.sahayak.booking.repository.BookingRepository;
import com.sahayak.booking.repository.PartnerLinkRepository;
import com.sahayak.booking.repository.PaymentOrderRepository;
import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.web.dto.PaymentDtos.CreateOrderRequest;
import com.sahayak.booking.web.dto.PaymentDtos.PaymentDto;
import com.sahayak.booking.web.dto.PaymentDtos.VerifyRequest;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Optional;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

class PaymentServiceTest {
    private final PaymentOrderRepository orders = mock(PaymentOrderRepository.class);
    private final BookingRepository bookings = mock(BookingRepository.class);
    private final PartnerLinkRepository partnerLinks = mock(PartnerLinkRepository.class);
    private final PaymentConfigClient config = mock(PaymentConfigClient.class);
    private final RazorpayClient razorpay = mock(RazorpayClient.class);
    private final SubscriptionPlanService plans = mock(SubscriptionPlanService.class);
    private final LiveWorkSubscriptionPlanService liveWorkPlans = mock(LiveWorkSubscriptionPlanService.class);
    private final PartnerAccessService access = mock(PartnerAccessService.class);
    private final UserAccessService userAccess = mock(UserAccessService.class);
    private final PaymentService service = new PaymentService(orders, bookings, partnerLinks, config, razorpay,
            plans, liveWorkPlans, access, userAccess,
            Clock.fixed(Instant.parse("2026-01-01T00:00:00Z"), ZoneOffset.UTC), new ObjectMapper());

    @Test
    void createsOnlineBookingPaymentOrderForItsCustomer() {
        UUID userId = UUID.randomUUID();
        Instant now = Instant.parse("2026-01-01T00:00:00Z");
        Booking booking = Booking.request("SHY-1", userId, "Customer", UUID.randomUUID().toString(),
                "Partner", "Electrician", "Electrical", "Repair", "Repair a switch",
                "A valid address", now.plusSeconds(3600), 500, false, now);
        UUID bookingId = booking.getId();
        booking.setPaymentStatus(BookingPaymentStatus.PAYMENT_REQUIRED);
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(
                true, "ONLINE", "RAZORPAY", "rzp_test_public", "server-secret", true, null, 2));
        when(orders.findByUserIdAndIdempotencyKey(userId, "booking-key")).thenReturn(Optional.empty());
        when(bookings.findById(bookingId)).thenReturn(Optional.of(booking));
        when(orders.findByUserIdAndPurposeAndStatusAndReferenceId(userId,
                PaymentOrder.Purpose.BOOKING, PaymentOrder.Status.CREATED, bookingId.toString()))
                .thenReturn(List.of());
        when(orders.saveAndFlush(any(PaymentOrder.class))).thenAnswer(call -> call.getArgument(0));
        when(razorpay.createOrder(anyString(), anyString(), eq(500), anyString()))
                .thenReturn("order_booking_1");

        PaymentDto result = service.createOrder(new AuthUser(userId, "CUSTOMER"), "booking-key",
                new CreateOrderRequest("BOOKING", bookingId.toString()));

        assertEquals(500, result.amountInr());
        assertEquals("BOOKING", result.purpose());
    }

    @Test
    void createsCommissionSettlementForCompletedBookingBalances() {
        UUID userId = UUID.randomUUID();
        Instant now = Instant.parse("2026-01-01T00:00:00Z");
        Booking completed = mock(Booking.class);
        when(completed.getCompletionServiceAmount()).thenReturn(null);
        when(completed.getBaseAmount()).thenReturn(1000);
        when(completed.getCompletionAdditionalCharges()).thenReturn(null);
        when(completed.getMaterials()).thenReturn(List.of());
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(
                true, "ONLINE", "RAZORPAY", "rzp_test_public", "server-secret", true, null, 2));
        when(partnerLinks.findByUserId(userId))
                .thenReturn(Optional.of(new PartnerLink(userId, "partner-listing", now)));
        when(bookings.findBySahayakIdAndStatus("partner-listing", BookingStatus.COMPLETED))
                .thenReturn(List.of(completed));
        when(orders.findByUserIdAndPurposeAndStatus(userId, PaymentOrder.Purpose.COMMISSION_SETTLEMENT,
                PaymentOrder.Status.PAID)).thenReturn(List.of());
        when(orders.findByUserIdAndIdempotencyKey(userId, "commission-key")).thenReturn(Optional.empty());
        when(orders.findByUserIdAndPurposeAndStatusAndReferenceId(userId,
                PaymentOrder.Purpose.COMMISSION_SETTLEMENT, PaymentOrder.Status.CREATED, null))
                .thenReturn(List.of());
        when(orders.saveAndFlush(any(PaymentOrder.class))).thenAnswer(call -> call.getArgument(0));
        when(razorpay.createOrder(anyString(), anyString(), eq(100), anyString()))
                .thenReturn("order_commission_1");

        PaymentDto result = service.createOrder(new AuthUser(userId, "SAHAYAK"), "commission-key",
                new CreateOrderRequest("COMMISSION_SETTLEMENT", null));

        assertEquals(100, result.amountInr());
        assertEquals("COMMISSION_SETTLEMENT", result.purpose());
    }

    @Test
    void createsPublishedBookingPlatformFeeOrder() {
        UUID userId = UUID.randomUUID();
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(
                true, "ONLINE", "RAZORPAY", "rzp_test_public", "server-secret", true, null, 2));
        when(orders.findByUserIdAndIdempotencyKey(userId, "platform-key")).thenReturn(Optional.empty());
        when(orders.findByUserIdAndPurposeAndStatusAndReferenceId(userId,
                PaymentOrder.Purpose.BOOKING_PLATFORM_FEE, PaymentOrder.Status.CREATED,
                "BOOKING_PLATFORM_FEE")).thenReturn(java.util.List.of());
        when(orders.saveAndFlush(any(PaymentOrder.class))).thenAnswer(call -> call.getArgument(0));
        when(razorpay.createOrder(anyString(), anyString(), eq(2), anyString()))
                .thenReturn("order_platform_1");

        var result = service.createOrder(new AuthUser(userId, "CUSTOMER"), "platform-key",
                new CreateOrderRequest("BOOKING_PLATFORM_FEE", "BOOKING_PLATFORM_FEE"));

        assertEquals(2, result.amountInr());
        assertEquals("BOOKING_PLATFORM_FEE", result.purpose());
        verify(razorpay).createOrder("rzp_test_public", "server-secret", 2, result.id().toString());
    }

    @Test
    void appliesOnePaidPlatformFeeCreditToOneBooking() {
        UUID userId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        PaymentOrder credit = new PaymentOrder(UUID.randomUUID(), userId, "platform-key",
                PaymentOrder.Purpose.BOOKING_PLATFORM_FEE, "BOOKING_PLATFORM_FEE",
                2, "RAZORPAY", Instant.now());
        credit.markPaid("pay_platform_1", Instant.now());
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(
                true, "ONLINE", "RAZORPAY", "rzp_test_public", "server-secret", true, null, 2));
        when(orders.findUnusedPlatformFeeCreditsForUpdate(
                userId, PaymentOrder.Purpose.BOOKING_PLATFORM_FEE, PaymentOrder.Status.PAID, 2))
                .thenReturn(java.util.List.of(credit));

        service.applyUnusedPlatformFeeCredit(new AuthUser(userId, "CUSTOMER"), bookingId);

        assertEquals(bookingId, credit.getAppliedBookingId());
        assertNotNull(credit.getAppliedAt());
        verify(orders).save(credit);
    }

    @Test
    void ignoresUnusedPlatformFeeCreditWhenPublishedChargeChanges() {
        UUID userId = UUID.randomUUID();
        PaymentOrder oldCredit = new PaymentOrder(UUID.randomUUID(), userId, "platform-key",
                PaymentOrder.Purpose.BOOKING_PLATFORM_FEE, "BOOKING_PLATFORM_FEE",
                2, "RAZORPAY", Instant.now());
        oldCredit.markPaid("pay_platform_1", Instant.now());
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(
                true, "ONLINE", "RAZORPAY", "rzp_test_public", "server-secret", true, null, 5));
        when(orders.findByUserIdAndPurposeAndStatusAndAppliedAtIsNullOrderByCreatedAtAsc(
                userId, PaymentOrder.Purpose.BOOKING_PLATFORM_FEE, PaymentOrder.Status.PAID))
                .thenReturn(java.util.List.of(oldCredit));

        assertFalse(service.hasUnusedPlatformFeeCredit(new AuthUser(userId, "CUSTOMER")));
    }

    @Test
    void adminHistoryReturnsRecentOrdersWithoutPaymentSecrets() {
        UUID userId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "subscription-key",
                PaymentOrder.Purpose.SUBSCRIPTION, "MONTHLY", 499, "RAZORPAY",
                Instant.parse("2026-01-01T00:00:00Z"));
        order.attachGatewayOrder("order_gateway_1");
        order.markPaid("pay_gateway_1", Instant.parse("2026-01-01T00:01:00Z"));
        when(orders.findAllByOrderByCreatedAtDesc(any(Pageable.class)))
                .thenReturn(new PageImpl<>(List.of(order)));

        var result = service.adminHistory();

        assertEquals(1, result.size());
        assertEquals(userId, result.get(0).userId());
        assertEquals("order_gateway_1", result.get(0).orderId());
        assertEquals("pay_gateway_1", result.get(0).paymentId());
        assertEquals("SUBSCRIPTION", result.get(0).purpose());
        assertEquals(499, result.get(0).amountInr());
        assertEquals("PAID", result.get(0).status());
        verify(orders).findAllByOrderByCreatedAtDesc(argThat(pageable -> pageable.getPageSize() == 500));
    }

    @Test
    void testAndLiveKeyModesCannotBeMixed() {
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_test_public", "server-secret", false));

        assertThrows(ApiException.class, () -> service.createOrder(
                new AuthUser(UUID.randomUUID(), "SAHAYAK"), "mode-key",
                new CreateOrderRequest("SUBSCRIPTION", "WEEKLY")));

        verifyNoInteractions(razorpay, bookings, orders);
    }

    @Test
    void verifiesRazorpayHmacAndRejectsTampering() throws Exception {
        String secret = "server-secret";
        String payload = "order_1|pay_1";
        javax.crypto.Mac mac = javax.crypto.Mac.getInstance("HmacSHA256");
        mac.init(new javax.crypto.spec.SecretKeySpec(secret.getBytes(java.nio.charset.StandardCharsets.UTF_8),
                "HmacSHA256"));
        String signature = java.util.HexFormat.of().formatHex(
                mac.doFinal(payload.getBytes(java.nio.charset.StandardCharsets.UTF_8)));

        assertTrue(RazorpaySignatureVerifier.matches(secret, "order_1", "pay_1", signature));
        assertFalse(RazorpaySignatureVerifier.matches(secret, "order_1", "pay_other", signature));
        assertFalse(RazorpaySignatureVerifier.matches("", "order_1", "pay_1", signature));
    }

    @Test
    void subscriptionOrderUsesPublishedServerPrice() {
        UUID userId = UUID.randomUUID();
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_test_public", "server-secret", true));
        when(orders.findByUserIdAndIdempotencyKey(userId, "plan-key")).thenReturn(Optional.empty());
        when(orders.findByUserIdAndPurposeAndStatusAndReferenceId(userId, PaymentOrder.Purpose.SUBSCRIPTION,
                PaymentOrder.Status.CREATED, "MONTHLY")).thenReturn(java.util.List.of());
        when(plans.requirePublished("MONTHLY"))
                .thenReturn(new SubscriptionPlanService.PaymentPlan("MONTHLY", 249, 30));
        when(orders.saveAndFlush(any(PaymentOrder.class))).thenAnswer(call -> call.getArgument(0));
        when(razorpay.createOrder(anyString(), anyString(), eq(249), anyString()))
                .thenReturn("order_subscription_1");

        var result = service.createOrder(new AuthUser(userId, "SAHAYAK"), "plan-key",
                new CreateOrderRequest("SUBSCRIPTION", "MONTHLY"));

        assertEquals(249, result.amountInr());
        assertEquals("SUBSCRIPTION", result.purpose());
        verify(razorpay).createOrder("rzp_test_public", "server-secret", 249, result.id().toString());
    }

    @Test
    void cancelsCreatedOrderWhenGatewayHasNoActivePayment() {
        UUID userId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "plan-key",
                PaymentOrder.Purpose.SUBSCRIPTION, "MONTHLY", 249, "RAZORPAY", Instant.now());
        order.attachGatewayOrder("order_subscription_1");
        when(orders.findForUpdate(order.getId(), userId)).thenReturn(Optional.of(order));
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_test_public", "server-secret", true));
        when(razorpay.hasActivePayments("rzp_test_public", "server-secret",
                "order_subscription_1", 249)).thenReturn(false);

        PaymentDto result = service.cancelOrder(new AuthUser(userId, "SAHAYAK"), order.getId());

        assertEquals("CANCELLED", result.status());
        assertEquals(PaymentOrder.Status.CANCELLED, order.getStatus());
    }

    @Test
    void doesNotCancelOrderWhileGatewayPaymentIsActive() {
        UUID userId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "plan-key",
                PaymentOrder.Purpose.SUBSCRIPTION, "MONTHLY", 249, "RAZORPAY", Instant.now());
        order.attachGatewayOrder("order_subscription_1");
        when(orders.findForUpdate(order.getId(), userId)).thenReturn(Optional.of(order));
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_test_public", "server-secret", true));
        when(razorpay.hasActivePayments("rzp_test_public", "server-secret",
                "order_subscription_1", 249)).thenReturn(true);

        assertThrows(ApiException.class,
                () -> service.cancelOrder(new AuthUser(userId, "SAHAYAK"), order.getId()));

        assertEquals(PaymentOrder.Status.CREATED, order.getStatus());
    }

    @Test
    void lateCaptureForCancelledOrderIsRefundedInsteadOfActivatingSubscription() throws Exception {
        UUID userId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "plan-key",
                PaymentOrder.Purpose.SUBSCRIPTION, "MONTHLY", 200, "RAZORPAY", Instant.now());
        order.attachGatewayOrder("order_subscription_1");
        order.cancel();
        String payload = "{\"event\":\"payment.captured\",\"payload\":{\"payment\":{\"entity\":{"
                + "\"id\":\"pay_subscription_1\",\"order_id\":\"order_subscription_1\","
                + "\"amount\":20000,\"currency\":\"INR\",\"status\":\"captured\"}}}}";
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(false, "PAY_AFTER_SERVICE",
                "RAZORPAY", "rzp_test_public", "server-secret", true, "webhook-secret"));
        when(orders.findByGatewayOrderIdForUpdate("order_subscription_1")).thenReturn(Optional.of(order));
        when(razorpay.refundPayment("rzp_test_public", "server-secret", "pay_subscription_1", 200,
                order.getId().toString(), order.getId().toString()))
                .thenReturn(new RazorpayClient.RefundResponse(
                        "refund_1", "pay_subscription_1", 20000, "INR", "pending"));

        service.handleWebhook(payload, webhookSignature("webhook-secret", payload));

        assertEquals(PaymentOrder.Status.REFUND_PENDING, order.getStatus());
        verifyNoInteractions(access);
    }

    @Test
    void subscriptionActivatesAccessOnlyAfterVerifiedPaymentAndOnlyOnce() throws Exception {
        UUID userId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "plan-key",
                PaymentOrder.Purpose.SUBSCRIPTION, "MONTHLY", 249, "RAZORPAY", Instant.now());
        order.attachGatewayOrder("order_subscription_1");
        when(orders.findForUpdate(order.getId(), userId)).thenReturn(Optional.of(order));
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_test_public", "server-secret", true));
        when(razorpay.verifyPayment(anyString(), anyString(), anyString(), anyString(), anyInt()))
                .thenReturn(RazorpayClient.PaymentVerification.CONFIRMED);
        when(plans.durationDays("MONTHLY")).thenReturn(30);
        String signature = signature("server-secret", "order_subscription_1", "pay_1");
        var verifyRequest = new com.sahayak.booking.web.dto.PaymentDtos.VerifyRequest(
                order.getId().toString(), "pay_1", signature);

        var paid = service.verify(new AuthUser(userId, "SAHAYAK"), verifyRequest);
        var replay = service.verify(new AuthUser(userId, "SAHAYAK"), verifyRequest);

        assertEquals("PAID", paid.status());
        assertEquals("PAID", replay.status());
        verify(access, times(1)).grantPaidSubscription(userId, "MONTHLY", order.getId(), 30);
    }

    @Test
    void bookingPaymentUpdatesOwnedBookingOnlyAfterSignatureVerification() throws Exception {
        UUID userId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "booking-key",
                PaymentOrder.Purpose.BOOKING, bookingId.toString(), 500, "RAZORPAY", Instant.now());
        order.attachGatewayOrder("order_booking_1");
        Booking booking = mock(Booking.class);
        when(orders.findForUpdate(order.getId(), userId)).thenReturn(Optional.of(order));
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_test_public", "server-secret", true));
        when(razorpay.verifyPayment(anyString(), anyString(), anyString(), anyString(), anyInt()))
                .thenReturn(RazorpayClient.PaymentVerification.CONFIRMED);
        when(bookings.findForUpdate(bookingId)).thenReturn(Optional.of(booking));
        when(booking.getCustomerId()).thenReturn(userId);
        when(booking.getStatus()).thenReturn(BookingStatus.PENDING);
        when(booking.getPaymentStatus()).thenReturn(BookingPaymentStatus.PAYMENT_REQUIRED);
        VerifyRequest request = new VerifyRequest(order.getId().toString(), "pay_booking_1",
                signature("server-secret", "order_booking_1", "pay_booking_1"));

        PaymentDto result = service.verify(new AuthUser(userId, "CUSTOMER"), request);

        assertEquals("PAID", result.status());
        verify(booking).setPaymentStatus(BookingPaymentStatus.PAID);
    }

    @Test
    void verifiesCompletedCheckoutAfterOnlinePaymentsAreDisabled() throws Exception {
        UUID userId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "booking-key",
                PaymentOrder.Purpose.BOOKING, bookingId.toString(), 500, "RAZORPAY", Instant.now());
        order.attachGatewayOrder("order_booking_1");
        Booking booking = mock(Booking.class);
        when(orders.findForUpdate(order.getId(), userId)).thenReturn(Optional.of(order));
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(false, "PAY_AFTER_SERVICE",
                "RAZORPAY", "rzp_test_public", "server-secret", true));
        when(razorpay.verifyPayment(anyString(), anyString(), anyString(), anyString(), anyInt()))
                .thenReturn(RazorpayClient.PaymentVerification.CONFIRMED);
        when(bookings.findForUpdate(bookingId)).thenReturn(Optional.of(booking));
        when(booking.getCustomerId()).thenReturn(userId);
        when(booking.getStatus()).thenReturn(BookingStatus.PENDING);
        when(booking.getPaymentStatus()).thenReturn(BookingPaymentStatus.PAYMENT_REQUIRED);
        VerifyRequest request = new VerifyRequest(order.getId().toString(), "pay_booking_1",
                signature("server-secret", "order_booking_1", "pay_booking_1"));

        PaymentDto result = service.verify(new AuthUser(userId, "CUSTOMER"), request);

        assertEquals("PAID", result.status());
        verify(booking).setPaymentStatus(BookingPaymentStatus.PAID);
    }

    @Test
    void invalidBookingPaymentSignatureMarksOrderFailedWithoutUpdatingBooking() throws Exception {
        UUID userId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "booking-key",
                PaymentOrder.Purpose.BOOKING, bookingId.toString(), 500, "RAZORPAY", Instant.now());
        order.attachGatewayOrder("order_booking_1");
        Booking booking = mock(Booking.class);
        when(orders.findForUpdate(order.getId(), userId)).thenReturn(Optional.of(order));
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_test_public", "server-secret", true));
        VerifyRequest request = new VerifyRequest(order.getId().toString(), "pay_booking_1",
                signature("wrong-secret", "order_booking_1", "pay_booking_1"));

        PaymentDto result = service.verify(new AuthUser(userId, "CUSTOMER"), request);

        assertEquals("FAILED", result.status());
        verify(bookings, never()).findForUpdate(bookingId);
        verify(booking, never()).setPaymentStatus(any());
    }

    @Test
    void providerPendingPaymentDoesNotActivateBooking() throws Exception {
        UUID userId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "booking-key",
                PaymentOrder.Purpose.BOOKING, UUID.randomUUID().toString(), 500, "RAZORPAY", Instant.now());
        order.attachGatewayOrder("order_booking_1");
        when(orders.findForUpdate(order.getId(), userId)).thenReturn(Optional.of(order));
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(false, "PAY_AFTER_SERVICE",
                "RAZORPAY", "rzp_test_public", "server-secret", true));
        when(razorpay.verifyPayment(anyString(), anyString(), anyString(), anyString(), anyInt()))
                .thenReturn(RazorpayClient.PaymentVerification.PENDING);
        VerifyRequest request = new VerifyRequest(order.getId().toString(), "pay_booking_1",
                signature("server-secret", "order_booking_1", "pay_booking_1"));

        PaymentDto result = service.verify(new AuthUser(userId, "CUSTOMER"), request);

        assertEquals("CREATED", result.status());
        verifyNoInteractions(bookings);
    }

    @Test
    void providerFailureMarksPaymentFailedWithoutActivatingBooking() throws Exception {
        UUID userId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "booking-key",
                PaymentOrder.Purpose.BOOKING, UUID.randomUUID().toString(), 500, "RAZORPAY", Instant.now());
        order.attachGatewayOrder("order_booking_1");
        when(orders.findForUpdate(order.getId(), userId)).thenReturn(Optional.of(order));
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(false, "PAY_AFTER_SERVICE",
                "RAZORPAY", "rzp_test_public", "server-secret", true));
        when(razorpay.verifyPayment(anyString(), anyString(), anyString(), anyString(), anyInt()))
                .thenReturn(RazorpayClient.PaymentVerification.FAILED);
        VerifyRequest request = new VerifyRequest(order.getId().toString(), "pay_booking_1",
                signature("server-secret", "order_booking_1", "pay_booking_1"));

        PaymentDto result = service.verify(new AuthUser(userId, "CUSTOMER"), request);

        assertEquals("FAILED", result.status());
        verifyNoInteractions(bookings);
    }

    @Test
    void capturedWebhookActivatesSubscriptionOnce() throws Exception {
        UUID userId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "plan-key",
                PaymentOrder.Purpose.SUBSCRIPTION, "MONTHLY", 200, "RAZORPAY", Instant.now());
        order.attachGatewayOrder("order_subscription_1");
        String payload = "{\"event\":\"payment.captured\",\"payload\":{\"payment\":{\"entity\":{"
                + "\"id\":\"pay_subscription_1\",\"order_id\":\"order_subscription_1\","
                + "\"amount\":20000,\"currency\":\"INR\",\"status\":\"captured\"}}}}";
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(false, "PAY_AFTER_SERVICE",
                "RAZORPAY", "rzp_test_public", "server-secret", true, "webhook-secret"));
        when(orders.findByGatewayOrderIdForUpdate("order_subscription_1")).thenReturn(Optional.of(order));
        when(plans.durationDays("MONTHLY")).thenReturn(30);

        service.handleWebhook(payload, webhookSignature("webhook-secret", payload));
        service.handleWebhook(payload, webhookSignature("webhook-secret", payload));

        assertEquals(PaymentOrder.Status.PAID, order.getStatus());
        assertEquals("pay_subscription_1", order.getGatewayPaymentId());
        verify(access, times(1)).grantPaidSubscription(userId, "MONTHLY", order.getId(), 30);
    }

    @Test
    void invalidWebhookSignatureDoesNotLookUpOrUpdateOrder() {
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(false, "PAY_AFTER_SERVICE",
                "RAZORPAY", "rzp_test_public", "server-secret", true, "webhook-secret"));

        assertThrows(ApiException.class, () -> service.handleWebhook("{}", "invalid"));

        verifyNoInteractions(orders, access, bookings);
    }

    private static String signature(String secret, String orderId, String paymentId) throws Exception {
        javax.crypto.Mac mac = javax.crypto.Mac.getInstance("HmacSHA256");
        mac.init(new javax.crypto.spec.SecretKeySpec(secret.getBytes(java.nio.charset.StandardCharsets.UTF_8),
                "HmacSHA256"));
        return java.util.HexFormat.of().formatHex(mac.doFinal(
                (orderId + "|" + paymentId).getBytes(java.nio.charset.StandardCharsets.UTF_8)));
    }

    private static String webhookSignature(String secret, String payload) throws Exception {
        javax.crypto.Mac mac = javax.crypto.Mac.getInstance("HmacSHA256");
        mac.init(new javax.crypto.spec.SecretKeySpec(secret.getBytes(java.nio.charset.StandardCharsets.UTF_8),
                "HmacSHA256"));
        return java.util.HexFormat.of().formatHex(mac.doFinal(
                payload.getBytes(java.nio.charset.StandardCharsets.UTF_8)));
    }
}
