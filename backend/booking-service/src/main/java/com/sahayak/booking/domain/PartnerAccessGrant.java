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
@Table(name = "partner_access_grants")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class PartnerAccessGrant {
    @Id
    private UUID id;
    @Column(name = "partner_id")
    private UUID partnerId;
    @Column(name = "starts_at")
    private Instant startsAt;
    @Column(name = "expires_at")
    private Instant expiresAt;
    private String reason;
    @Column(name = "created_by")
    private String createdBy;
    @Column(name = "created_at")
    private Instant createdAt;
    @Column(name = "revoked_at")
    private Instant revokedAt;
    @Column(name = "revoked_by")
    private String revokedBy;
    @Column(name = "usage_limit")
    private Integer usageLimit;
    @Column(name = "usage_count", nullable = false)
    private int usageCount;

    public PartnerAccessGrant(UUID partnerId, Instant expiresAt, String reason, String actor, Instant now) {
        this(partnerId, now, expiresAt, reason, actor, now);
    }

    public PartnerAccessGrant(UUID partnerId, Instant startsAt, Instant expiresAt,
                              String reason, String actor, Instant now) {
        this(partnerId, startsAt, expiresAt, reason, actor, now, null, 0);
    }

    public PartnerAccessGrant(UUID partnerId, Instant startsAt, Instant expiresAt,
                              String reason, String actor, Instant now,
                              Integer usageLimit, int usageCount) {
        this.id = UUID.randomUUID();
        this.partnerId = partnerId;
        this.startsAt = startsAt;
        this.expiresAt = expiresAt;
        this.reason = reason;
        this.createdBy = actor;
        this.createdAt = now;
        this.usageLimit = usageLimit;
        this.usageCount = usageCount;
    }

    public static PartnerAccessGrant freeTrial(UUID partnerId, Instant expiresAt, Instant now) {
        return new PartnerAccessGrant(partnerId, now, expiresAt, "FREE_TRIAL", "SYSTEM", now, 3, 0);
    }

    public void setUsageLimit(int limit) {
        usageLimit = limit;
    }

    public boolean consumeUsage() {
        if (usageLimit == null || usageCount >= usageLimit) {
            return false;
        }
        usageCount++;
        return true;
    }

    public void revoke(String actor, Instant now) {
        if (revokedAt == null) {
            revokedAt = now;
            revokedBy = actor;
        }
    }
}
