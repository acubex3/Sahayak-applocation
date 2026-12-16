package com.sahayak.catalogue.domain;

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
@Table(name = "partner_rate_proposals")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class PartnerRateProposal {
    @Id
    private UUID id;
    @Column(name = "sahayak_id", nullable = false)
    private String sahayakId;
    private String title;
    private String subtitle;
    private int price;
    private String status;
    @Column(name = "created_at")
    private Instant createdAt;

    public PartnerRateProposal(String sahayakId, String title, String subtitle, int price) {
        this.id = UUID.randomUUID();
        this.sahayakId = sahayakId;
        this.title = title;
        this.subtitle = subtitle;
        this.price = price;
        this.status = "PENDING";
        this.createdAt = Instant.now();
    }

    public void supersede() { status = "SUPERSEDED"; }
    public void accept() { status = "ACCEPTED"; }
    public void withdraw() { status = "WITHDRAWN"; }
    public boolean isPending() { return "PENDING".equals(status); }
}
