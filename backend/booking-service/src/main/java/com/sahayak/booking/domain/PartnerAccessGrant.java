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

    public PartnerAccessGrant(UUID partnerId, Instant expiresAt, String reason, String actor, Instant now) {
        this(partnerId, now, expiresAt, reason, actor, now);
    }

    public PartnerAccessGrant(UUID partnerId, Instant startsAt, Instant expiresAt,
                              String reason, String actor, Instant now) {
        this.id = UUID.randomUUID();
        this.partnerId = partnerId;
        this.startsAt = startsAt;
        this.expiresAt = expiresAt;
        this.reason = reason;
        this.createdBy = actor;
        this.createdAt = now;
    }

    public void revoke(String actor, Instant now) {
        if (revokedAt == null) {
            revokedAt = now;
            revokedBy = actor;
        }
    }
}
