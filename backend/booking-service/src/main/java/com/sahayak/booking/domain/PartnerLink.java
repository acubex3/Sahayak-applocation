package com.sahayak.booking.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

/**
 * Links a partner account to the Sahayak listing they are allowed to act for.
 * Stand-in until an admin verification flow exists.
 */
@Entity
@Table(name = "partner_links")
@Getter
@NoArgsConstructor
public class PartnerLink {

    @Id
    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "sahayak_id", nullable = false, unique = true, length = 64)
    private String sahayakId;

    @Column(name = "linked_at", nullable = false)
    private Instant linkedAt;

    public PartnerLink(UUID userId, String sahayakId, Instant linkedAt) {
        this.userId = userId;
        this.sahayakId = sahayakId;
        this.linkedAt = linkedAt;
    }
}
