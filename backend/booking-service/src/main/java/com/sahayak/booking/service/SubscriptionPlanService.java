package com.sahayak.booking.service;

import com.sahayak.booking.domain.SubscriptionPlanPrice;
import com.sahayak.booking.repository.SubscriptionPlanPriceRepository;
import com.sahayak.common.error.ApiException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.Set;

@Service
public class SubscriptionPlanService {
    private static final Set<String> TYPES = Set.of("WEEKLY", "MONTHLY", "SINGLE");
    public record PlanDto(String type, Integer price, boolean enabled, Instant updatedAt) {
        static PlanDto from(SubscriptionPlanPrice plan) {
            return new PlanDto(plan.getPlanType(), plan.getPrice(), plan.isEnabled(), plan.getUpdatedAt());
        }
    }
    private final SubscriptionPlanPriceRepository plans;
    private final Clock clock;

    public SubscriptionPlanService(SubscriptionPlanPriceRepository plans, Clock clock) {
        this.plans = plans;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public List<PlanDto> list() {
        return plans.findAll().stream().map(PlanDto::from).toList();
    }

    @Transactional
    public PlanDto configure(String type, int price, boolean enabled) {
        if (!TYPES.contains(type) || price < 1 || price > 50000) {
            throw ApiException.badRequest("Invalid subscription plan or price");
        }
        SubscriptionPlanPrice plan = plans.findById(type)
                .orElseThrow(() -> ApiException.notFound("Subscription plan not found"));
        plan.configure(price, enabled, clock.instant());
        return PlanDto.from(plan);
    }
}
