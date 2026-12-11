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
    @Column(name = "updated_at")
    private Instant updatedAt;

    public void configure(int price, boolean enabled, Instant now) {
        this.price = price;
        this.enabled = enabled;
        this.updatedAt = now;
    }

    public void publish(Instant now) {
        this.publishedPrice = this.price;
        this.updatedAt = now;
    }
}
