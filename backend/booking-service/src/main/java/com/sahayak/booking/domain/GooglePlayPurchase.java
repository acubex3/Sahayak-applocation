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
@Table(name = "google_play_purchases")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class GooglePlayPurchase {

    @Id
    private UUID id;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(nullable = false, length = 40)
    private String purpose;

    @Column(name = "reference_id", nullable = false, length = 64)
    private String referenceId;

    @Column(name = "product_id", nullable = false, length = 128)
    private String productId;

    @Column(name = "purchase_token_hash", nullable = false, unique = true, length = 64)
    private String purchaseTokenHash;

    @Column(name = "order_id", length = 128)
    private String orderId;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    public GooglePlayPurchase(UUID id, UUID userId, String purpose, String referenceId, String productId,
                              String purchaseTokenHash, String orderId, Instant createdAt) {
        this.id = id;
        this.userId = userId;
        this.purpose = purpose;
        this.referenceId = referenceId;
        this.productId = productId;
        this.purchaseTokenHash = purchaseTokenHash;
        this.orderId = orderId;
        this.createdAt = createdAt;
    }
}
