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
    private static final int SINGLE_CREDIT_VALIDITY_DAYS = 36_500;
    public record PlanDto(String type, Integer price, boolean enabled, String description, Instant updatedAt) {
        static PlanDto from(SubscriptionPlanPrice plan) {
            return new PlanDto(plan.getPlanType(), plan.getPrice(), plan.isEnabled(),
                    plan.getDescription(), plan.getUpdatedAt());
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
    public PlanDto configure(String type, int price, boolean enabled, String description) {
        if (!TYPES.contains(type) || price < 1 || price > 50000) {
            throw ApiException.badRequest("Invalid subscription plan or price");
        }
        String cleanDescription = description == null ? "" : description.trim();
        if (cleanDescription.length() > 1000) {
            throw ApiException.badRequest("Plan description must be 1000 characters or fewer");
        }
        SubscriptionPlanPrice plan = plans.findById(type)
                .orElseThrow(() -> ApiException.notFound("Subscription plan not found"));
        plan.configure(price, enabled, cleanDescription, clock.instant());
        return PlanDto.from(plan);
    }

    public record PublishedPlanDto(String type, int price, String description) {}

    public record PaymentPlan(String type, int price, int durationDays) {}

    @Transactional(readOnly = true)
    public PaymentPlan requirePublished(String type) {
        if (!TYPES.contains(type)) {
            throw ApiException.badRequest("Invalid subscription plan");
        }
        SubscriptionPlanPrice plan = plans.findById(type)
                .filter(p -> p.getPublishedPrice() != null && p.getPublishedPrice() > 0)
                .orElseThrow(() -> ApiException.notFound("Subscription plan is not published"));
        return new PaymentPlan(type, plan.getPublishedPrice(), durationDays(type));
    }

    public int durationDays(String type) {
        return switch (type) {
            case "WEEKLY" -> 7;
            case "MONTHLY" -> 30;
            case "SINGLE" -> SINGLE_CREDIT_VALIDITY_DAYS;
            default -> throw ApiException.badRequest("Invalid subscription plan");
        };
    }

    @Transactional(readOnly = true)
    public List<PublishedPlanDto> published() {
        return plans.findAll().stream()
                .filter(p -> p.getPublishedPrice() != null)
                .map(p -> new PublishedPlanDto(
                        p.getPlanType(), p.getPublishedPrice(), p.getPublishedDescription()))
                .toList();
    }

    @Transactional
    public List<PublishedPlanDto> publish() {
        List<SubscriptionPlanPrice> all = plans.findAll();
        if (all.size() != TYPES.size()
                || !all.stream().map(SubscriptionPlanPrice::getPlanType).collect(java.util.stream.Collectors.toSet()).equals(TYPES)
                || all.stream().anyMatch(p -> p.getPrice() == null)) {
            throw ApiException.badRequest("Save prices for all three plans before publishing");
        }
        Instant now = clock.instant();
        all.forEach(p -> p.publish(now));
        return all.stream()
                .map(p -> new PublishedPlanDto(
                        p.getPlanType(), p.getPublishedPrice(), p.getPublishedDescription()))
                .toList();
    }
}
