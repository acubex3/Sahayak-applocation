package com.sahayak.booking.repository;

import com.sahayak.booking.domain.LiveWorkSubscriptionPlanPrice;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface LiveWorkSubscriptionPlanPriceRepository
        extends JpaRepository<LiveWorkSubscriptionPlanPrice, LiveWorkSubscriptionPlanPrice.Key> {
    List<LiveWorkSubscriptionPlanPrice> findByPlanScopeOrderByPlanType(String planScope);
    Optional<LiveWorkSubscriptionPlanPrice> findByPlanScopeAndPlanType(String planScope, String planType);
}
