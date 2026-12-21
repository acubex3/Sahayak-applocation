package com.sahayak.booking.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "user_access_grants")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class UserAccessGrant {
    @Id
    private UUID id;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(nullable = false, length = 32)
    private String product;

    @Column(name = "starts_at", nullable = false)
    private Instant startsAt;

    @Column(name = "expires_at", nullable = false)
    private Instant expiresAt;

    @Column(nullable = false, length = 128)
    private String reason;

    @Column(name = "created_by", nullable = false, length = 255)
    private String createdBy;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    @Column(name = "revoked_at")
    private Instant revokedAt;

    @Column(name = "usage_limit")
    private Integer usageLimit;

    @Column(name = "usage_count", nullable = false)
    private int usageCount;

    public UserAccessGrant(UUID userId, String product, Instant startsAt, Instant expiresAt,
                           String reason, String createdBy, Instant createdAt,
                           Integer usageLimit, int usageCount) {
        this.id = UUID.randomUUID();
        this.userId = userId;
        this.product = product;
        this.startsAt = startsAt;
        this.expiresAt = expiresAt;
        this.reason = reason;
        this.createdBy = createdBy;
        this.createdAt = createdAt;
        this.usageLimit = usageLimit;
        this.usageCount = usageCount;
    }

    public boolean consumeUsage() {
        if (usageLimit == null || usageCount >= usageLimit) {
            return false;
        }
        usageCount++;
        return true;
    }

    public void setUsageLimit(int limit) {
        usageLimit = limit;
    }
}
