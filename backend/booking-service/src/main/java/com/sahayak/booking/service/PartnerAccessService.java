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
    private static final int FREE_TRIAL_ACCEPTANCES = 3;
    private static final Duration FREE_TRIAL_DURATION = Duration.ofDays(36500);

    private final PartnerAccessGrantRepository grants;
    private final Clock clock;

    public PartnerAccessService(PartnerAccessGrantRepository grants, Clock clock) {
        this.grants = grants;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public List<GrantDto> list(UUID partnerId) {
        return grants.findByPartnerIdOrderByCreatedAtDesc(partnerId).stream().map(GrantDto::from).toList();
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
        Instant startsAt = grants.findByPartnerIdOrderByCreatedAtDesc(partnerId).stream()
                .filter(grant -> grant.getRevokedAt() == null && grant.getExpiresAt().isAfter(now))
                .map(PartnerAccessGrant::getExpiresAt)
                .max(Instant::compareTo)
                .orElse(now);
        Instant expiresAt = startsAt.plus(Duration.ofDays(durationDays));
        return GrantDto.from(grants.save(new PartnerAccessGrant(
                partnerId, startsAt, expiresAt, reason, "PAYMENT", now)));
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
        List<PartnerAccessGrant> active = grants.findActiveForUpdate(partnerId, now);
        if (active.stream().anyMatch(grant -> grant.getUsageLimit() == null)) {
            return;
        }
        for (PartnerAccessGrant grant : active) {
            if (grant.consumeUsage()) {
                return;
            }
        }
        ensureFreeTrial(partnerId);
        PartnerAccessGrant trial = grants.findFreeTrialForUpdate(partnerId)
                .orElseThrow(() -> new IllegalStateException("Free trial access grant was not created"));
        if (trial.consumeUsage()) {
            return;
        }
        throw ApiException.conflict(
                "Your " + FREE_TRIAL_ACCEPTANCES
                        + " free booking acceptances are used. Choose a subscription to accept more bookings.");
    }

    @Transactional(readOnly = true)
    public boolean hasActiveAccess(UUID partnerId) {
        return grants.existsUsableAccess(partnerId, clock.instant());
    }

    private void ensureFreeTrial(UUID partnerId) {
        Instant now = clock.instant();
        grants.ensureFreeTrial(
                UUID.randomUUID(), partnerId, now, now.plus(FREE_TRIAL_DURATION));
    }
}
