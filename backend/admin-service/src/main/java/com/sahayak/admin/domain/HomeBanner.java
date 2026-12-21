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
@Table(name = "home_banners")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class HomeBanner {
    @Id
    private UUID id;

    @Column(name = "tag_text", length = 80)
    private String tagText;

    @Column(name = "headline_line_1", nullable = false, length = 120)
    private String headlineLine1;

    @Column(name = "headline_line_2", length = 120)
    private String headlineLine2;

    @Column(length = 240)
    private String subtitle;

    @Column(name = "button_text", length = 48)
    private String buttonText;

    @Column(name = "background_image_url", length = 1000)
    private String backgroundImageUrl;

    @Column(name = "foreground_image_url", length = 1000)
    private String foregroundImageUrl;

    @Column(name = "style_config", nullable = false, columnDefinition = "text")
    private String styleConfig = "{}";

    @Column(name = "animation_config", nullable = false, columnDefinition = "text")
    private String animationConfig = "{}";

    @Column(name = "tap_action", nullable = false, length = 32)
    private String tapAction = "NONE";

    @Column(name = "target_url", length = 1000)
    private String targetUrl;

    @Column(nullable = false, length = 24)
    private String audience = "ALL_USERS";

    @Column(name = "target_city", length = 120)
    private String targetCity;

    @Column(name = "target_area", length = 120)
    private String targetArea;

    @Column(name = "starts_at")
    private Instant startsAt;

    @Column(name = "ends_at")
    private Instant endsAt;

    @Column(nullable = false, length = 16)
    private String status = "DRAFT";

    @Column(name = "order_index", nullable = false)
    private int orderIndex;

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

    public HomeBanner(UUID id, UUID adminId, Instant now) {
        this.id = id;
        this.createdBy = adminId;
        this.updatedBy = adminId;
        this.createdAt = now;
        this.updatedAt = now;
    }

    public void update(HomeBannerData data, UUID adminId, Instant now) {
        tagText = data.tagText();
        headlineLine1 = data.headlineLine1();
        headlineLine2 = data.headlineLine2();
        subtitle = data.subtitle();
        buttonText = data.buttonText();
        backgroundImageUrl = data.backgroundImageUrl();
        foregroundImageUrl = data.foregroundImageUrl();
        styleConfig = data.styleConfig();
        animationConfig = data.animationConfig();
        tapAction = data.tapAction();
        targetUrl = data.targetUrl();
        audience = data.audience();
        targetCity = data.targetCity();
        targetArea = data.targetArea();
        startsAt = data.startsAt();
        endsAt = data.endsAt();
        orderIndex = data.orderIndex();
        updatedBy = adminId;
        updatedAt = now;
    }

    public void publish(UUID adminId, Instant now) {
        status = "PUBLISHED";
        updatedBy = adminId;
        updatedAt = now;
    }

    public void saveAsDraft(UUID adminId, Instant now) {
        status = "DRAFT";
        updatedBy = adminId;
        updatedAt = now;
    }

    public void disable(UUID adminId, Instant now) {
        status = "DISABLED";
        updatedBy = adminId;
        updatedAt = now;
    }

    public void setOrderIndex(int orderIndex, UUID adminId, Instant now) {
        this.orderIndex = orderIndex;
        updatedBy = adminId;
        updatedAt = now;
    }

    public record HomeBannerData(
            String tagText,
            String headlineLine1,
            String headlineLine2,
            String subtitle,
            String buttonText,
            String backgroundImageUrl,
            String foregroundImageUrl,
            String styleConfig,
            String animationConfig,
            String tapAction,
            String targetUrl,
            String audience,
            String targetCity,
            String targetArea,
            Instant startsAt,
            Instant endsAt,
            int orderIndex) {
    }
}
