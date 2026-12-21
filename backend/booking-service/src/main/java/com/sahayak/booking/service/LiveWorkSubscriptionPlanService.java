package com.sahayak.booking.service;

import com.sahayak.booking.domain.LiveWorkSubscriptionPlanPrice;
import com.sahayak.booking.repository.LiveWorkSubscriptionPlanPriceRepository;
import com.sahayak.common.error.ApiException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.Set;

@Service
public class LiveWorkSubscriptionPlanService {
    private static final Set<String> SCOPES = Set.of("POST", "ACCEPT");
    private static final Set<String> TYPES = Set.of("WEEKLY", "MONTHLY", "SINGLE");
    private static final int SINGLE_CREDIT_VALIDITY_DAYS = 36_500;

    public record PlanDto(String scope, String type, Integer price, boolean enabled,
                          Integer publishedPrice, Instant updatedAt) {
        static PlanDto from(LiveWorkSubscriptionPlanPrice plan) {
            return new PlanDto(plan.getPlanScope(), plan.getPlanType(), plan.getPrice(),
                    plan.isEnabled(), plan.getPublishedPrice(), plan.getUpdatedAt());
        }
    }

    public record PublishedPlanDto(String scope, String type, int price) {
    }

    public record PaymentPlan(String scope, String type, int price, int durationDays) {
    }

    private final LiveWorkSubscriptionPlanPriceRepository plans;
    private final Clock clock;

    public LiveWorkSubscriptionPlanService(LiveWorkSubscriptionPlanPriceRepository plans, Clock clock) {
        this.plans = plans;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public List<PlanDto> list(String scope) {
        requireScope(scope);
        return plans.findByPlanScopeOrderByPlanType(scope).stream().map(PlanDto::from).toList();
    }

    @Transactional
    public PlanDto configure(String scope, String type, int price, boolean enabled) {
        requireScope(scope);
        requireType(type);
        if (price < 1 || price > 50_000) {
            throw ApiException.badRequest("Invalid Live Work subscription price");
        }
        LiveWorkSubscriptionPlanPrice plan = plans.findByPlanScopeAndPlanType(scope, type)
                .orElseThrow(() -> ApiException.notFound("Live Work subscription plan not found"));
        plan.configure(price, enabled, clock.instant());
        return PlanDto.from(plan);
    }

    @Transactional
    public List<PublishedPlanDto> publish(String scope) {
        requireScope(scope);
        List<LiveWorkSubscriptionPlanPrice> configured = plans.findByPlanScopeOrderByPlanType(scope);
        if (configured.size() != TYPES.size()
                || !configured.stream().map(LiveWorkSubscriptionPlanPrice::getPlanType)
                .collect(java.util.stream.Collectors.toSet()).equals(TYPES)
                || configured.stream().anyMatch(plan -> plan.getPrice() == null)) {
            throw ApiException.badRequest("Save prices for all three Live Work plans before publishing");
        }
        Instant now = clock.instant();
        configured.forEach(plan -> plan.publish(now));
        return configured.stream().map(plan -> new PublishedPlanDto(
                plan.getPlanScope(), plan.getPlanType(), plan.getPublishedPrice())).toList();
    }

    @Transactional(readOnly = true)
    public List<PublishedPlanDto> published(String scope) {
        requireScope(scope);
        return plans.findByPlanScopeOrderByPlanType(scope).stream()
                .filter(plan -> plan.isEnabled() && plan.getPublishedPrice() != null)
                .map(plan -> new PublishedPlanDto(
                        plan.getPlanScope(), plan.getPlanType(), plan.getPublishedPrice()))
                .toList();
    }

    @Transactional(readOnly = true)
    public PaymentPlan requirePublished(String scope, String type) {
        requireScope(scope);
        requireType(type);
        LiveWorkSubscriptionPlanPrice plan = plans.findByPlanScopeAndPlanType(scope, type)
                .filter(candidate -> candidate.isEnabled() && candidate.getPublishedPrice() != null
                        && candidate.getPublishedPrice() > 0)
                .orElseThrow(() -> ApiException.notFound("Live Work subscription plan is not published"));
        return new PaymentPlan(scope, type, plan.getPublishedPrice(), durationDays(type));
    }

    public int durationDays(String type) {
        return switch (type) {
            case "WEEKLY" -> 7;
            case "MONTHLY" -> 30;
            case "SINGLE" -> SINGLE_CREDIT_VALIDITY_DAYS;
            default -> throw ApiException.badRequest("Invalid Live Work subscription plan");
        };
    }

    private void requireScope(String scope) {
        if (!SCOPES.contains(scope)) {
            throw ApiException.badRequest("Invalid Live Work subscription scope");
        }
    }

    private void requireType(String type) {
        if (!TYPES.contains(type)) {
            throw ApiException.badRequest("Invalid Live Work subscription plan");
        }
    }
}
