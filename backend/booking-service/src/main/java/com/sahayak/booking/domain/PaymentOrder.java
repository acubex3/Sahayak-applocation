package com.sahayak.booking.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import com.sahayak.common.error.ApiException;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "payment_orders", uniqueConstraints = {
        @UniqueConstraint(name = "uk_payment_user_idempotency", columnNames = {"user_id", "idempotency_key"}),
        @UniqueConstraint(name = "uk_payment_gateway_order", columnNames = "gateway_order_id"),
        @UniqueConstraint(name = "uk_payment_gateway_payment", columnNames = "gateway_payment_id")
})
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class PaymentOrder {
    public enum Purpose {
        BOOKING, COMMISSION_SETTLEMENT, SUBSCRIPTION,
        LIVE_WORK_POST_SUBSCRIPTION, LIVE_WORK_ACCEPT_SUBSCRIPTION,
        BOOKING_PLATFORM_FEE
    }
    public enum Status { CREATED, PAID, REFUND_PENDING, REFUNDED, REFUND_FAILED, FAILED, CANCELLED }

    @Id
    private UUID id;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "idempotency_key", nullable = false, length = 128)
    private String idempotencyKey;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 32)
    private Purpose purpose;

    @Column(name = "reference_id", length = 64)
    private String referenceId;

    @Column(name = "amount_inr", nullable = false)
    private int amountInr;

    @Column(nullable = false, length = 32)
    private String gateway;

    @Column(name = "gateway_order_id", length = 128)
    private String gatewayOrderId;

    @Column(name = "gateway_payment_id", length = 128)
    private String gatewayPaymentId;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 16)
    private Status status;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "paid_at")
    private Instant paidAt;

    @Column(name = "failure_reason", length = 500)
    private String failureReason;

    @Column(name = "gateway_refund_id", length = 128)
    private String gatewayRefundId;

    @Column(name = "refund_status", length = 32)
    private String refundStatus;

    @Column(name = "applied_at")
    private Instant appliedAt;

    @Column(name = "applied_booking_id")
    private UUID appliedBookingId;

    public PaymentOrder(UUID id, UUID userId, String idempotencyKey, Purpose purpose,
                        String referenceId, int amountInr, String gateway, Instant createdAt) {
        this.id = id;
        this.userId = userId;
        this.idempotencyKey = idempotencyKey;
        this.purpose = purpose;
        this.referenceId = referenceId;
        this.amountInr = amountInr;
        this.gateway = gateway;
        this.status = Status.CREATED;
        this.createdAt = createdAt;
    }

    public void attachGatewayOrder(String gatewayOrderId) {
        this.gatewayOrderId = gatewayOrderId;
    }

    public void markPaid(String gatewayPaymentId, Instant paidAt) {
        this.gatewayPaymentId = gatewayPaymentId;
        this.paidAt = paidAt;
        this.failureReason = null;
        this.status = Status.PAID;
    }

    public void markFailed(String reason) {
        this.failureReason = reason == null ? "Payment verification failed"
                : reason.substring(0, Math.min(reason.length(), 500));
        this.status = Status.FAILED;
    }

    public void cancel() {
        if (status != Status.CREATED) {
            throw ApiException.conflict("Only an unpaid payment order can be cancelled");
        }
        this.failureReason = "Cancelled by user";
        this.status = Status.CANCELLED;
    }

    public void markRefund(String refundId, String providerStatus) {
        this.gatewayRefundId = refundId;
        this.refundStatus = providerStatus;
        this.failureReason = null;
        this.status = switch (providerStatus.toLowerCase(java.util.Locale.ROOT)) {
            case "processed" -> Status.REFUNDED;
            case "failed" -> Status.REFUND_FAILED;
            default -> Status.REFUND_PENDING;
        };
    }

    public void markApplied(UUID bookingId, Instant appliedAt) {
        this.appliedBookingId = bookingId;
        this.appliedAt = appliedAt;
    }
}
