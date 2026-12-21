package com.sahayak.booking.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.time.Instant;
import java.util.Objects;

@Entity
@Table(name = "live_work_subscription_plan_prices")
@IdClass(LiveWorkSubscriptionPlanPrice.Key.class)
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class LiveWorkSubscriptionPlanPrice {
    @Id
    @Column(name = "plan_scope")
    private String planScope;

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

    public static class Key implements Serializable {
        private String planScope;
        private String planType;

        public Key() {
        }

        public Key(String planScope, String planType) {
            this.planScope = planScope;
            this.planType = planType;
        }

        @Override
        public boolean equals(Object other) {
            if (this == other) return true;
            if (!(other instanceof Key key)) return false;
            return Objects.equals(planScope, key.planScope) && Objects.equals(planType, key.planType);
        }

        @Override
        public int hashCode() {
            return Objects.hash(planScope, planType);
        }
    }
}
