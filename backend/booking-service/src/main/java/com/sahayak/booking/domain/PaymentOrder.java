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
    public enum Purpose { BOOKING, COMMISSION_SETTLEMENT, SUBSCRIPTION }
    public enum Status { CREATED, PAID }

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
        this.status = Status.PAID;
    }
}
