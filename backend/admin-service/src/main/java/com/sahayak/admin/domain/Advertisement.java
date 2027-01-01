package com.sahayak.admin.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "advertisements")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Advertisement {
    @Id
    private UUID id;

    @Column(nullable = false, length = 120)
    private String title;

    @Column(length = 240)
    private String subtitle;

    @Column(name = "image_url", length = 1000)
    private String imageUrl;

    @Column(name = "button_text", length = 48)
    private String buttonText;

    @Column(name = "target_type", nullable = false, length = 24)
    private String targetType;

    @Column(name = "target_url", length = 1000)
    private String targetUrl;

    @Column(nullable = false, columnDefinition = "text")
    private String positions;

    @Column(nullable = false)
    private int priority;

    @Column(name = "display_order", nullable = false)
    private int displayOrder;

    @Column(nullable = false)
    private boolean enabled;

    @Column(name = "starts_at")
    private Instant startsAt;

    @Column(name = "ends_at")
    private Instant endsAt;

    @Column(name = "image_width")
    private Integer imageWidth;

    @Column(name = "image_height")
    private Integer imageHeight;

    @Column(name = "background_color", length = 16)
    private String backgroundColor;

    @Column(name = "object_fit", length = 16)
    private String objectFit;

    @Column(nullable = false)
    private long impressions;

    @Column(nullable = false)
    private long clicks;

    @Version
    @Column(nullable = false)
    private long version;

    @Column(name = "created_by", nullable = false, updatable = false)
    private UUID createdBy;

    @Column(name = "updated_by", nullable = false)
    private UUID updatedBy;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    public Advertisement(UUID id, UUID adminId, Instant now) {
        this.id = id;
        createdBy = adminId;
        updatedBy = adminId;
        createdAt = now;
        updatedAt = now;
    }

    public void update(AdvertisementData data, UUID adminId, Instant now) {
        title = data.title();
        subtitle = data.subtitle();
        imageUrl = data.imageUrl();
        buttonText = data.buttonText();
        targetType = data.targetType();
        targetUrl = data.targetUrl();
        positions = data.positions();
        priority = data.priority();
        displayOrder = data.displayOrder();
        enabled = data.enabled();
        startsAt = data.startsAt();
        endsAt = data.endsAt();
        imageWidth = data.imageWidth();
        imageHeight = data.imageHeight();
        backgroundColor = data.backgroundColor();
        objectFit = data.objectFit();
        updatedBy = adminId;
        updatedAt = now;
    }

    public record AdvertisementData(
            String title,
            String subtitle,
            String imageUrl,
            String buttonText,
            String targetType,
            String targetUrl,
            String positions,
            int priority,
            int displayOrder,
            boolean enabled,
            Instant startsAt,
            Instant endsAt,
            Integer imageWidth,
            Integer imageHeight,
            String backgroundColor,
            String objectFit) {
    }
}
