package com.sahayak.booking.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;

@Entity
@Table(name = "subscription_plan_prices")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class SubscriptionPlanPrice {
    @Id
    @Column(name = "plan_type")
    private String planType;
    private Integer price;
    private boolean enabled;
    @Column(name = "published_price")
    private Integer publishedPrice;
    @Column(name = "display_name")
    private String displayName;
    @Column(name = "duration_days")
    private Integer durationDays;
    @Column(name = "published_display_name")
    private String publishedDisplayName;
    @Column(name = "published_duration_days")
    private Integer publishedDurationDays;
    @Column(columnDefinition = "TEXT")
    private String description;
    @Column(name = "published_description", columnDefinition = "TEXT")
    private String publishedDescription;
    @Column(name = "updated_at")
    private Instant updatedAt;

    public void configure(int price, boolean enabled, Instant now) {
        this.price = price;
        this.enabled = enabled;
        this.updatedAt = now;
    }

    public SubscriptionPlanPrice(String planType, String displayName, int durationDays,
                                 int price, boolean enabled, Instant now) {
        this.planType = planType;
        this.displayName = displayName;
        this.durationDays = durationDays;
        this.price = price;
        this.enabled = enabled;
        this.updatedAt = now;
    }

    public SubscriptionPlanPrice(String planType, String displayName, int durationDays,
                                 int price, boolean enabled, String description, Instant now) {
        this(planType, displayName, durationDays, price, enabled, now);
        this.description = description;
    }

    public void configure(String displayName, int durationDays, int price, boolean enabled, Instant now) {
        this.displayName = displayName;
        this.durationDays = durationDays;
        configure(price, enabled, now);
    }

    public void configure(String displayName, int durationDays, int price, boolean enabled,
                          String description, Instant now) {
        configure(displayName, durationDays, price, enabled, now);
        this.description = description;
    }

    public void publish(Instant now) {
        this.publishedPrice = this.price;
        this.publishedDisplayName = this.displayName;
        this.publishedDurationDays = this.durationDays;
        this.publishedDescription = this.description;
        this.updatedAt = now;
    }

    public void unpublish(Instant now) {
        this.publishedPrice = null;
        this.publishedDisplayName = null;
        this.publishedDurationDays = null;
        this.publishedDescription = null;
        this.updatedAt = now;
    }

    public String effectiveDisplayName() {
        return displayName == null || displayName.isBlank() ? planType : displayName;
    }

    public int effectiveDurationDays() {
        return durationDays == null || durationDays < 1 ? 30 : durationDays;
    }

    public String effectivePublishedDisplayName() {
        return publishedDisplayName == null || publishedDisplayName.isBlank()
                ? effectiveDisplayName() : publishedDisplayName;
    }

    public int effectivePublishedDurationDays() {
        return publishedDurationDays == null || publishedDurationDays < 1
                ? effectiveDurationDays() : publishedDurationDays;
    }

    public String effectiveDescription() {
        return description == null ? "" : description;
    }

    public String effectivePublishedDescription() {
        return publishedDescription == null ? "" : publishedDescription;
    }
}
