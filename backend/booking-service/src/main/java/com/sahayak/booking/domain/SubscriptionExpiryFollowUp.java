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
@Table(name = "subscription_expiry_followups",
        uniqueConstraints = @UniqueConstraint(name = "uk_subscription_followup_booking", columnNames = "booking_id"))
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class SubscriptionExpiryFollowUp {

    public enum Status { PENDING, QUEUED, SUPPRESSED, FAILED }

    @Id
    private UUID id;

    @Column(name = "booking_id", nullable = false)
    private UUID bookingId;

    @Column(name = "customer_id", nullable = false)
    private UUID customerId;

    @Column(name = "sahayak_id", nullable = false, length = 64)
    private String sahayakId;

    @Column(name = "scheduled_at", nullable = false)
    private Instant scheduledAt;

    @Column(name = "next_attempt_at", nullable = false)
    private Instant nextAttemptAt;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 16)
    private Status status;

    @Column(nullable = false)
    private int attempts;

    @Column(name = "processed_at")
    private Instant processedAt;

    @Column(name = "last_error", length = 500)
    private String lastError;

    public SubscriptionExpiryFollowUp(UUID bookingId, UUID customerId, String sahayakId,
                                      Instant completedAt, Instant scheduledAt) {
        this.id = UUID.randomUUID();
        this.bookingId = bookingId;
        this.customerId = customerId;
        this.sahayakId = sahayakId;
        this.scheduledAt = scheduledAt;
        this.nextAttemptAt = scheduledAt;
        this.status = Status.PENDING;
        this.attempts = 0;
        if (!scheduledAt.isAfter(completedAt)) {
            throw new IllegalArgumentException("Follow-up must be scheduled after completion");
        }
    }

    public void markQueued(Instant now) {
        status = Status.QUEUED;
        processedAt = now;
        lastError = null;
    }

    public void markSuppressed(Instant now) {
        status = Status.SUPPRESSED;
        processedAt = now;
        lastError = null;
    }

    public void markFailed(String error, Instant retryAt, boolean giveUp, Instant now) {
        attempts++;
        lastError = error == null ? null : error.substring(0, Math.min(error.length(), 500));
        if (giveUp) {
            status = Status.FAILED;
            processedAt = now;
        } else {
            nextAttemptAt = retryAt;
        }
    }
}
