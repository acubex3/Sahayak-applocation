package com.sahayak.booking.service;

import com.sahayak.booking.domain.SubscriptionPlanPrice;
import com.sahayak.booking.repository.SubscriptionPlanPriceRepository;
import com.sahayak.common.error.ApiException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

@Service
public class SubscriptionPlanService {
    private static final Set<String> TYPES = Set.of("WEEKLY", "MONTHLY", "SINGLE");
    private static final int SINGLE_CREDIT_VALIDITY_DAYS = 36_500;
    private static final Map<String, Integer> LEGACY_DURATIONS =
            Map.of("WEEKLY", 7, "MONTHLY", 30, "SINGLE", SINGLE_CREDIT_VALIDITY_DAYS);
    public record PlanDto(String type, Integer price, boolean enabled, Instant updatedAt,
                          String label, int durationDays, Integer publishedPrice, boolean published) {
        static PlanDto from(SubscriptionPlanPrice plan) {
            return new PlanDto(plan.getPlanType(), plan.getPrice(), plan.isEnabled(), plan.getUpdatedAt(),
                    plan.effectiveDisplayName(), plan.effectiveDurationDays(), plan.getPublishedPrice(),
                    plan.getPublishedPrice() != null);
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
        if (!validType(type) || price < 1 || price > 50000) {
            throw ApiException.badRequest("Invalid subscription plan or price");
        }
        SubscriptionPlanPrice plan = plans.findById(type)
                .orElseThrow(() -> ApiException.notFound("Subscription plan not found"));
        plan.configure(price, enabled, clock.instant());
        return PlanDto.from(plan);
    }

    @Transactional
    public PlanDto configure(String type, String label, Integer durationDays, int price, boolean enabled) {
        if (!validType(type) || price < 1 || price > 50000) {
            throw ApiException.badRequest("Invalid subscription plan or price");
        }
        SubscriptionPlanPrice plan = plans.findById(type)
                .orElseThrow(() -> ApiException.notFound("Subscription plan not found"));
        String cleanLabel = requireLabel(label == null ? plan.effectiveDisplayName() : label);
        int duration = durationDays == null ? plan.effectiveDurationDays() : durationDays;
        if (duration < 1 || duration > SINGLE_CREDIT_VALIDITY_DAYS) {
            throw ApiException.badRequest("Plan duration must be between 1 and 36500 days");
        }
        plan.configure(cleanLabel, duration, price, enabled, clock.instant());
        return PlanDto.from(plan);
    }

    @Transactional
    public PlanDto create(String type, String label, int price, int durationDays, boolean enabled) {
        String key = type == null ? "" : type.trim().toUpperCase(Locale.ROOT);
        String cleanLabel = requireLabel(label);
        if (!validType(key) || TYPES.contains(key) || price < 1 || price > 50000
                || durationDays < 1 || durationDays > SINGLE_CREDIT_VALIDITY_DAYS) {
            throw ApiException.badRequest("Invalid subscription tier details");
        }
        if (plans.existsById(key)) throw ApiException.conflict("A subscription tier with this ID already exists");
        Instant now = clock.instant();
        return PlanDto.from(plans.save(new SubscriptionPlanPrice(key, cleanLabel, durationDays, price, enabled, now)));
    }

    @Transactional
    public void delete(String type) {
        if (!validType(type) || TYPES.contains(type)) {
            throw ApiException.badRequest("Built-in subscription plans cannot be deleted");
        }
        SubscriptionPlanPrice plan = plans.findById(type)
                .orElseThrow(() -> ApiException.notFound("Subscription plan not found"));
        plan.configure(plan.getPrice() == null ? 1 : plan.getPrice(), false, clock.instant());
        plan.unpublish(clock.instant());
    }

    public record PublishedPlanDto(String type, int price, String label, int durationDays) {}

    public record PaymentPlan(String type, int price, int durationDays) {}

    @Transactional(readOnly = true)
    public PaymentPlan requirePublished(String type) {
        if (!validType(type)) {
            throw ApiException.badRequest("Invalid subscription plan");
        }
        SubscriptionPlanPrice plan = plans.findById(type)
                .filter(p -> p.isEnabled() && p.getPublishedPrice() != null && p.getPublishedPrice() > 0)
                .orElseThrow(() -> ApiException.notFound("Subscription plan is not published"));
        return new PaymentPlan(type, plan.getPublishedPrice(), plan.effectivePublishedDurationDays());
    }

    public int durationDays(String type) {
        return switch (type) {
            case "WEEKLY" -> 7;
            case "MONTHLY" -> 30;
            case "SINGLE" -> SINGLE_CREDIT_VALIDITY_DAYS;
            default -> plans.findById(type).map(SubscriptionPlanPrice::effectivePublishedDurationDays)
                    .orElseThrow(() -> ApiException.badRequest("Invalid subscription plan"));
        };
    }

    @Transactional(readOnly = true)
    public List<PublishedPlanDto> published() {
        return plans.findAll().stream()
                .filter(p -> p.isEnabled() && p.getPublishedPrice() != null)
                .map(p -> new PublishedPlanDto(p.getPlanType(), p.getPublishedPrice(),
                        p.effectivePublishedDisplayName(), p.effectivePublishedDurationDays()))
                .toList();
    }

    @Transactional
    public List<PublishedPlanDto> publish() {
        List<SubscriptionPlanPrice> all = plans.findAll();
        if (!all.stream().map(SubscriptionPlanPrice::getPlanType)
                .collect(java.util.stream.Collectors.toSet()).containsAll(TYPES)
                || all.stream().filter(p -> TYPES.contains(p.getPlanType())).anyMatch(p -> p.getPrice() == null)
                || all.stream().anyMatch(p -> p.isEnabled() && p.getPrice() == null)) {
            throw ApiException.badRequest("Save prices for all three plans before publishing");
        }
        Instant now = clock.instant();
        all.forEach(p -> {
            if (p.isEnabled()) p.publish(now);
            else p.unpublish(now);
        });
        return all.stream().filter(SubscriptionPlanPrice::isEnabled)
                .map(p -> new PublishedPlanDto(p.getPlanType(), p.getPublishedPrice(),
                        p.effectivePublishedDisplayName(), p.effectivePublishedDurationDays())).toList();
    }

    private static boolean validType(String type) {
        return type != null && type.matches("[A-Z][A-Z0-9_]{1,31}");
    }

    private static String requireLabel(String label) {
        if (label == null || label.isBlank() || label.trim().length() > 80) {
            throw ApiException.badRequest("Plan name is required and must be at most 80 characters");
        }
        return label.trim();
    }
}
