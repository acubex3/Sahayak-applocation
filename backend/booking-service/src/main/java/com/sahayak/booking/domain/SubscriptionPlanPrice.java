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
    @Column(nullable = false, columnDefinition = "TEXT")
    private String description = "";
    @Column(name = "published_price")
    private Integer publishedPrice;
    @Column(name = "published_description", nullable = false, columnDefinition = "TEXT")
    private String publishedDescription = "";
    @Column(name = "updated_at")
    private Instant updatedAt;

    public void configure(int price, boolean enabled, String description, Instant now) {
        this.price = price;
        this.enabled = enabled;
        this.description = description;
        this.updatedAt = now;
    }

    public void publish(Instant now) {
        this.publishedPrice = this.price;
        this.publishedDescription = this.description;
        this.updatedAt = now;
    }
}
