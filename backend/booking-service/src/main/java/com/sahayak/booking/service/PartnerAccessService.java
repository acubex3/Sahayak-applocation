package com.sahayak.booking.service;

import com.sahayak.booking.domain.PartnerAccessGrant;
import com.sahayak.booking.repository.PartnerAccessGrantRepository;
import com.sahayak.common.error.ApiException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;
import java.time.Duration;
import java.util.List;
import java.util.UUID;

@Service
public class PartnerAccessService {
    public record GrantDto(UUID id, Instant startsAt, Instant expiresAt, String reason, Instant revokedAt) {
        static GrantDto from(PartnerAccessGrant grant) {
            return new GrantDto(grant.getId(), grant.getStartsAt(), grant.getExpiresAt(),
                    grant.getReason(), grant.getRevokedAt());
        }
    }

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

    public void requireAccess(UUID partnerId) {
        if (grants.findActiveForUpdate(partnerId, clock.instant()).isEmpty()) {
            throw ApiException.conflict("No active access. Contact admin; subscriptions are not available yet");
        }
    }

    @Transactional(readOnly = true)
    public boolean hasActiveAccess(UUID partnerId) {
        Instant now = clock.instant();
        return grants.existsByPartnerIdAndRevokedAtIsNullAndStartsAtLessThanEqualAndExpiresAtGreaterThan(
                partnerId, now, now);
    }
}
