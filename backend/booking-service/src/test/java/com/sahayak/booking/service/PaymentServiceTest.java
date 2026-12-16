package com.sahayak.booking.service;

import com.sahayak.booking.client.PaymentConfigClient;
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
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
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
    private final PartnerAccessService access = mock(PartnerAccessService.class);
    private final PaymentService service = new PaymentService(orders, bookings, partnerLinks, config, razorpay,
            plans, access, Clock.fixed(Instant.parse("2026-01-01T00:00:00Z"), ZoneOffset.UTC));

    @Test
    void createsGatewayOrderUsingAmountFromOwnedBooking() {
        UUID userId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        Booking booking = mock(Booking.class);
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_public", "server-secret", true));
        when(orders.findByUserIdAndIdempotencyKey(userId, "booking-key")).thenReturn(Optional.empty());
        when(orders.findByUserIdAndPurposeAndStatusAndReferenceId(userId, PaymentOrder.Purpose.BOOKING,
                PaymentOrder.Status.CREATED, bookingId.toString())).thenReturn(java.util.List.of());
        when(bookings.findById(bookingId)).thenReturn(Optional.of(booking));
        when(booking.getCustomerId()).thenReturn(userId);
        when(booking.getStatus()).thenReturn(BookingStatus.PENDING);
        when(booking.getPaymentStatus()).thenReturn(BookingPaymentStatus.PAYMENT_REQUIRED);
        when(booking.getBaseAmount()).thenReturn(1350);
        when(orders.saveAndFlush(any(PaymentOrder.class))).thenAnswer(call -> call.getArgument(0));
        when(razorpay.createOrder(anyString(), anyString(), eq(1350), anyString()))
                .thenReturn("order_gateway_1");

        var result = service.createOrder(new AuthUser(userId, "CUSTOMER"), "booking-key",
                new CreateOrderRequest("BOOKING", bookingId.toString()));

        assertEquals(1350, result.amountInr());
        assertEquals("order_gateway_1", result.orderId());
        verify(razorpay).createOrder("rzp_public", "server-secret", 1350,
                result.id().toString());
    }

    @Test
    void nonOnlineModeFailsWithoutCallingGateway() {
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "PAY_AFTER_SERVICE",
                "RAZORPAY", null, null, true));

        assertThrows(ApiException.class, () -> service.createOrder(
                new AuthUser(UUID.randomUUID(), "CUSTOMER"), "key",
                new CreateOrderRequest("BOOKING", UUID.randomUUID().toString())));
        verifyNoInteractions(razorpay, bookings, orders);
    }

    @Test
    void idempotentRetryReturnsPersistedOrderWithoutCallingGatewayAgain() {
        UUID userId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        PaymentOrder saved = new PaymentOrder(UUID.randomUUID(), userId, "same-key",
                PaymentOrder.Purpose.BOOKING, bookingId.toString(), 1350, "RAZORPAY", Instant.now());
        saved.attachGatewayOrder("order_existing");
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_public", "server-secret", true));
        when(orders.findByUserIdAndIdempotencyKey(userId, "same-key")).thenReturn(Optional.of(saved));

        var result = service.createOrder(new AuthUser(userId, "CUSTOMER"), "same-key",
                new CreateOrderRequest("BOOKING", bookingId.toString()));

        assertEquals(saved.getId(), result.id());
        assertEquals("order_existing", result.orderId());
        verifyNoInteractions(razorpay, bookings);
    }

    @Test
    void retryAfterCancelledCheckoutReusesPendingGatewayOrder() {
        UUID userId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        PaymentOrder pending = new PaymentOrder(UUID.randomUUID(), userId, "first-key",
                PaymentOrder.Purpose.BOOKING, bookingId.toString(), 1350, "RAZORPAY", Instant.now());
        pending.attachGatewayOrder("order_existing");
        Booking booking = mock(Booking.class);
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_public", "server-secret", true));
        when(orders.findByUserIdAndIdempotencyKey(userId, "retry-key")).thenReturn(Optional.empty());
        when(bookings.findById(bookingId)).thenReturn(Optional.of(booking));
        when(booking.getCustomerId()).thenReturn(userId);
        when(booking.getStatus()).thenReturn(BookingStatus.PENDING);
        when(booking.getPaymentStatus()).thenReturn(BookingPaymentStatus.PAYMENT_REQUIRED);
        when(booking.getBaseAmount()).thenReturn(1350);
        when(orders.findByUserIdAndPurposeAndStatusAndReferenceId(userId, PaymentOrder.Purpose.BOOKING,
                PaymentOrder.Status.CREATED, bookingId.toString())).thenReturn(java.util.List.of(pending));

        PaymentDto result = service.createOrder(new AuthUser(userId, "CUSTOMER"), "retry-key",
                new CreateOrderRequest("BOOKING", bookingId.toString()));

        assertEquals(pending.getId(), result.id());
        assertEquals("order_existing", result.orderId());
        assertEquals(1350, result.amountInr());
        verify(razorpay, never()).createOrder(anyString(), anyString(), anyInt(), anyString());
        verify(orders, never()).saveAndFlush(any(PaymentOrder.class));
    }

    @Test
    void recoversProviderOrderAfterCreateResponseIsLost() {
        UUID userId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        Booking booking = mock(Booking.class);
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_public", "server-secret", true));
        when(orders.findByUserIdAndIdempotencyKey(userId, "booking-key")).thenReturn(Optional.empty());
        when(orders.findByUserIdAndPurposeAndStatusAndReferenceId(userId, PaymentOrder.Purpose.BOOKING,
                PaymentOrder.Status.CREATED, bookingId.toString())).thenReturn(java.util.List.of());
        when(bookings.findById(bookingId)).thenReturn(Optional.of(booking));
        when(booking.getCustomerId()).thenReturn(userId);
        when(booking.getStatus()).thenReturn(BookingStatus.PENDING);
        when(booking.getPaymentStatus()).thenReturn(BookingPaymentStatus.PAYMENT_REQUIRED);
        when(booking.getBaseAmount()).thenReturn(1350);
        when(orders.saveAndFlush(any(PaymentOrder.class))).thenAnswer(call -> call.getArgument(0));
        when(razorpay.createOrder(anyString(), anyString(), eq(1350), anyString()))
                .thenThrow(new ApiException(HttpStatus.BAD_GATEWAY, "Could not create a payment order"));
        when(razorpay.findOrderByReceipt(anyString(), anyString(), eq(1350), anyString()))
                .thenReturn(Optional.of("order_recovered"));

        PaymentDto result = service.createOrder(new AuthUser(userId, "CUSTOMER"), "booking-key",
                new CreateOrderRequest("BOOKING", bookingId.toString()));

        assertEquals("order_recovered", result.orderId());
        verify(razorpay).findOrderByReceipt("rzp_public", "server-secret", 1350,
                result.id().toString());
        verify(orders, times(2)).saveAndFlush(any(PaymentOrder.class));
    }

    @Test
    void retryRecoversPreviouslyPersistedOrderBeforeCreatingAnother() {
        UUID userId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        PaymentOrder pending = new PaymentOrder(UUID.randomUUID(), userId, "first-key",
                PaymentOrder.Purpose.BOOKING, bookingId.toString(), 1350, "RAZORPAY", Instant.now());
        Booking booking = mock(Booking.class);
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_public", "server-secret", true));
        when(orders.findByUserIdAndIdempotencyKey(userId, "retry-key")).thenReturn(Optional.empty());
        when(bookings.findById(bookingId)).thenReturn(Optional.of(booking));
        when(booking.getCustomerId()).thenReturn(userId);
        when(booking.getStatus()).thenReturn(BookingStatus.PENDING);
        when(booking.getPaymentStatus()).thenReturn(BookingPaymentStatus.PAYMENT_REQUIRED);
        when(booking.getBaseAmount()).thenReturn(1350);
        when(orders.findByUserIdAndPurposeAndStatusAndReferenceId(userId, PaymentOrder.Purpose.BOOKING,
                PaymentOrder.Status.CREATED, bookingId.toString())).thenReturn(java.util.List.of(pending));
        when(orders.saveAndFlush(any(PaymentOrder.class))).thenAnswer(call -> call.getArgument(0));
        when(razorpay.findOrderByReceipt("rzp_public", "server-secret", 1350, pending.getId().toString()))
                .thenReturn(Optional.of("order_recovered"));

        PaymentDto result = service.createOrder(new AuthUser(userId, "CUSTOMER"), "retry-key",
                new CreateOrderRequest("BOOKING", bookingId.toString()));

        assertEquals(pending.getId(), result.id());
        assertEquals("order_recovered", result.orderId());
        verify(razorpay, never()).createOrder(anyString(), anyString(), anyInt(), anyString());
        verify(orders).saveAndFlush(pending);
    }

    @Test
    void pendingOrderWithOutdatedAmountCannotBeRetried() {
        UUID userId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        PaymentOrder pending = new PaymentOrder(UUID.randomUUID(), userId, "first-key",
                PaymentOrder.Purpose.BOOKING, bookingId.toString(), 1350, "RAZORPAY", Instant.now());
        pending.attachGatewayOrder("order_existing");
        Booking booking = mock(Booking.class);
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_public", "server-secret", true));
        when(orders.findByUserIdAndIdempotencyKey(userId, "retry-key")).thenReturn(Optional.empty());
        when(bookings.findById(bookingId)).thenReturn(Optional.of(booking));
        when(booking.getCustomerId()).thenReturn(userId);
        when(booking.getStatus()).thenReturn(BookingStatus.PENDING);
        when(booking.getPaymentStatus()).thenReturn(BookingPaymentStatus.PAYMENT_REQUIRED);
        when(booking.getBaseAmount()).thenReturn(1500);
        when(orders.findByUserIdAndPurposeAndStatusAndReferenceId(userId, PaymentOrder.Purpose.BOOKING,
                PaymentOrder.Status.CREATED, bookingId.toString())).thenReturn(java.util.List.of(pending));

        assertThrows(ApiException.class, () -> service.createOrder(
                new AuthUser(userId, "CUSTOMER"), "retry-key",
                new CreateOrderRequest("BOOKING", bookingId.toString())));

        verify(razorpay, never()).createOrder(anyString(), anyString(), anyInt(), anyString());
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
                "rzp_public", "server-secret", true));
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
        verify(razorpay).createOrder("rzp_public", "server-secret", 249, result.id().toString());
    }

    @Test
    void subscriptionActivatesAccessOnlyAfterVerifiedPaymentAndOnlyOnce() throws Exception {
        UUID userId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "plan-key",
                PaymentOrder.Purpose.SUBSCRIPTION, "MONTHLY", 249, "RAZORPAY", Instant.now());
        order.attachGatewayOrder("order_subscription_1");
        when(orders.findForUpdate(order.getId(), userId)).thenReturn(Optional.of(order));
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_public", "server-secret", true));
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
                "rzp_public", "server-secret", true));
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
                "RAZORPAY", "rzp_public", "server-secret", true));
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
    void invalidBookingPaymentSignatureDoesNotUpdateBooking() throws Exception {
        UUID userId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        PaymentOrder order = new PaymentOrder(UUID.randomUUID(), userId, "booking-key",
                PaymentOrder.Purpose.BOOKING, bookingId.toString(), 500, "RAZORPAY", Instant.now());
        order.attachGatewayOrder("order_booking_1");
        Booking booking = mock(Booking.class);
        when(orders.findForUpdate(order.getId(), userId)).thenReturn(Optional.of(order));
        when(config.get()).thenReturn(new PaymentConfigClient.PaymentSettings(true, "ONLINE", "RAZORPAY",
                "rzp_public", "server-secret", true));
        VerifyRequest request = new VerifyRequest(order.getId().toString(), "pay_booking_1",
                signature("wrong-secret", "order_booking_1", "pay_booking_1"));

        assertThrows(ApiException.class,
                () -> service.verify(new AuthUser(userId, "CUSTOMER"), request));
        verify(bookings, never()).findForUpdate(bookingId);
        verify(booking, never()).setPaymentStatus(any());
    }

    private static String signature(String secret, String orderId, String paymentId) throws Exception {
        javax.crypto.Mac mac = javax.crypto.Mac.getInstance("HmacSHA256");
        mac.init(new javax.crypto.spec.SecretKeySpec(secret.getBytes(java.nio.charset.StandardCharsets.UTF_8),
                "HmacSHA256"));
        return java.util.HexFormat.of().formatHex(mac.doFinal(
                (orderId + "|" + paymentId).getBytes(java.nio.charset.StandardCharsets.UTF_8)));
    }
}
