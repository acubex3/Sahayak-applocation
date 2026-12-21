package com.sahayak.booking.service;

import com.sahayak.booking.domain.PartnerAccessGrant;
import com.sahayak.booking.repository.PartnerAccessGrantRepository;
import com.sahayak.common.error.ApiException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;
import java.time.Duration;
import java.util.UUID;
import java.util.List;

@Service
public class PartnerAccessService {
    public record GrantDto(
            UUID id,
            Instant startsAt,
            Instant expiresAt,
            String reason,
            Instant revokedAt,
            Integer usageLimit,
            int usageCount) {
        static GrantDto from(PartnerAccessGrant grant) {
            return new GrantDto(grant.getId(), grant.getStartsAt(), grant.getExpiresAt(),
                    grant.getReason(), grant.getRevokedAt(), grant.getUsageLimit(), grant.getUsageCount());
        }
    }

    private static final String FREE_TRIAL_REASON = "FREE_TRIAL";
    private static final Duration FREE_TRIAL_DURATION = Duration.ofDays(36500);

    private final PartnerAccessGrantRepository grants;
    private final AccessPolicyService policies;
    private final Clock clock;

    public PartnerAccessService(PartnerAccessGrantRepository grants, AccessPolicyService policies, Clock clock) {
        this.grants = grants;
        this.policies = policies;
        this.clock = clock;
    }

    @Transactional
    public List<GrantDto> list(UUID partnerId) {
        AccessPolicyService.PolicyDto policy = policies.current();
        if (policy.sahayakBookingFreeEnabled() && policy.sahayakBookingFreeLimit() > 0) {
            ensureFreeTrial(partnerId, policy.sahayakBookingFreeLimit());
        }
        return grants.findByPartnerIdOrderByCreatedAtDesc(partnerId).stream()
                .filter(grant -> !FREE_TRIAL_REASON.equals(grant.getReason())
                        || policy.sahayakBookingFreeEnabled())
                .map(GrantDto::from).toList();
    }

    @Transactional
    public GrantDto grant(UUID partnerId, Instant expiresAt, String reason, String actor) {
        Instant now = clock.instant();
        if (expiresAt == null || !expiresAt.isAfter(now)) {
            throw ApiException.badRequest("Access expiry must be in the future");
        }
        String cleanedReason = reason == null || reason.isBlank() ? null : reason.trim();
        return GrantDto.from(grants.save(new PartnerAccessGrant(partnerId, expiresAt, cleanedReason, actor, now)));
    }

    @Transactional
    public GrantDto grantPaidSubscription(UUID partnerId, String planType, UUID paymentOrderId, int durationDays) {
        if (durationDays <= 0) {
            throw ApiException.badRequest("Subscription duration is invalid");
        }
        String reason = "SUBSCRIPTION:" + planType + ":" + paymentOrderId;
        var existing = grants.findByPartnerIdAndReason(partnerId, reason);
        if (existing.isPresent()) {
            return GrantDto.from(existing.get());
        }
        Instant now = clock.instant();
        boolean singleCredit = "SINGLE".equals(planType);
        Instant startsAt = singleCredit ? now : grants.findByPartnerIdOrderByCreatedAtDesc(partnerId).stream()
                .filter(grant -> grant.getRevokedAt() == null
                        && grant.getUsageLimit() == null
                        && grant.getExpiresAt().isAfter(now))
                .map(PartnerAccessGrant::getExpiresAt)
                .max(Instant::compareTo)
                .orElse(now);
        Instant expiresAt = startsAt.plus(Duration.ofDays(durationDays));
        return GrantDto.from(grants.save(new PartnerAccessGrant(
                partnerId, startsAt, expiresAt, reason, "PAYMENT", now,
                singleCredit ? 1 : null, 0)));
    }

    @Transactional
    public GrantDto revoke(UUID partnerId, UUID grantId, String actor) {
        PartnerAccessGrant grant = grants.findForUpdate(grantId, partnerId)
                .orElseThrow(() -> ApiException.notFound("Access grant not found"));
        grant.revoke(actor, clock.instant());
        return GrantDto.from(grant);
    }

    @Transactional
    public void requireAccess(UUID partnerId) {
        Instant now = clock.instant();
        AccessPolicyService.PolicyDto policy = policies.current();
        boolean freeTrialEnabled = policy.sahayakBookingFreeEnabled()
                && policy.sahayakBookingFreeLimit() > 0;
        List<PartnerAccessGrant> active = grants.findActiveForUpdate(partnerId, now);
        for (PartnerAccessGrant grant : active) {
            if (FREE_TRIAL_REASON.equals(grant.getReason()) && !freeTrialEnabled) {
                continue;
            }
            if (FREE_TRIAL_REASON.equals(grant.getReason())) {
                grant.setUsageLimit(policy.sahayakBookingFreeLimit());
            }
            if (grant.getUsageLimit() == null) {
                return;
            }
            if (grant.consumeUsage()) {
                return;
            }
        }
        if (freeTrialEnabled) {
            ensureFreeTrial(partnerId, policy.sahayakBookingFreeLimit());
            PartnerAccessGrant trial = grants.findFreeTrialForUpdate(partnerId)
                    .orElseThrow(() -> new IllegalStateException("Free trial access grant was not created"));
            trial.setUsageLimit(policy.sahayakBookingFreeLimit());
            if (trial.consumeUsage()) {
                return;
            }
        }
        throw ApiException.conflict("An active booking subscription is required to accept more bookings");
    }

    @Transactional(readOnly = true)
    public boolean hasActiveAccess(UUID partnerId) {
        AccessPolicyService.PolicyDto policy = policies.current();
        return grants.findByPartnerIdOrderByCreatedAtDesc(partnerId).stream()
                .anyMatch(grant -> grant.getRevokedAt() == null
                        && grant.getStartsAt().isBefore(clock.instant())
                        && grant.getExpiresAt().isAfter(clock.instant())
                        && (grant.getUsageLimit() == null || grant.getUsageCount() < grant.getUsageLimit())
                        && (!FREE_TRIAL_REASON.equals(grant.getReason())
                        || policy.sahayakBookingFreeEnabled()));
    }

    private void ensureFreeTrial(UUID partnerId, int limit) {
        Instant now = clock.instant();
        grants.ensureFreeTrial(
                UUID.randomUUID(), partnerId, now, now.plus(FREE_TRIAL_DURATION), limit);
    }
}
