package com.sahayak.booking.service;

import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.UserAccessGrant;
import com.sahayak.booking.repository.UserAccessGrantRepository;
import com.sahayak.common.error.ApiException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Set;
import java.util.UUID;

@Service
public class UserAccessService {
    public static final String CLIENT_BOOKING = "CLIENT_BOOKING";
    public static final String LIVE_WORK_POST = "LIVE_WORK_POST";
    public static final String LIVE_WORK_ACCEPT = "LIVE_WORK_ACCEPT";
    private static final Set<String> LIVE_WORK_PRODUCTS = Set.of(LIVE_WORK_POST, LIVE_WORK_ACCEPT);
    private static final String FREE_TRIAL = "FREE_TRIAL";

    public record AccessGrantDto(UUID id, String product, Instant startsAt, Instant expiresAt,
                                 String reason, Instant revokedAt, Integer usageLimit, int usageCount) {
        static AccessGrantDto from(UserAccessGrant grant) {
            return new AccessGrantDto(grant.getId(), grant.getProduct(), grant.getStartsAt(),
                    grant.getExpiresAt(), grant.getReason(), grant.getRevokedAt(),
                    grant.getUsageLimit(), grant.getUsageCount());
        }
    }

    private final UserAccessGrantRepository grants;
    private final AccessPolicyService policies;
    private final Clock clock;

    public UserAccessService(UserAccessGrantRepository grants,
                             AccessPolicyService policies,
                             Clock clock) {
        this.grants = grants;
        this.policies = policies;
        this.clock = clock;
    }

    @Transactional
    public boolean consumeClientBookingFreeAccess(UUID userId) {
        AccessPolicyService.PolicyDto policy = policies.current();
        if (!policy.clientBookingFreeEnabled() || policy.clientBookingFreeLimit() == 0) {
            return false;
        }
        return consumeFreeGrant(userId, CLIENT_BOOKING, policy.clientBookingFreeLimit());
    }

    @Transactional
    public boolean consumeLiveWorkAccess(UUID userId, String product) {
        if (!LIVE_WORK_PRODUCTS.contains(product)) {
            throw ApiException.badRequest("Unsupported Live Work access product");
        }
        Instant now = clock.instant();
        List<UserAccessGrant> activeGrants = grants.findActiveForUpdate(userId, product, now);
        for (UserAccessGrant grant : activeGrants) {
            if (FREE_TRIAL.equals(grant.getReason())) {
                continue;
            }
            if (grant.getUsageLimit() == null) {
                return false;
            }
            if (grant.consumeUsage()) {
                return false;
            }
        }

        AccessPolicyService.PolicyDto policy = policies.current();
        boolean enabled = LIVE_WORK_POST.equals(product)
                ? policy.liveWorkPostFreeEnabled() : policy.liveWorkAcceptFreeEnabled();
        int limit = LIVE_WORK_POST.equals(product)
                ? policy.liveWorkPostFreeLimit() : policy.liveWorkAcceptFreeLimit();
        if (enabled && limit > 0 && consumeFreeGrant(userId, product, limit)) {
            return true;
        }
        throw new ApiException(HttpStatus.FORBIDDEN,
                "An active Live Work " + product.toLowerCase().replace('_', ' ') + " subscription is required");
    }

    @Transactional
    public void grantPaidLiveWorkSubscription(UUID userId, String product, String planType,
                                              UUID paymentOrderId, int durationDays) {
        if (!LIVE_WORK_PRODUCTS.contains(product) || durationDays < 1) {
            throw ApiException.badRequest("Invalid Live Work subscription");
        }
        String reason = "PAYMENT:" + paymentOrderId;
        if (grants.findByUserIdAndProductAndReason(userId, product, reason).isPresent()) {
            return;
        }

        Instant now = clock.instant();
        Instant startsAt = now;
        if (!"SINGLE".equalsIgnoreCase(planType)) {
            startsAt = grants.findByUserIdAndProductOrderByCreatedAtDesc(userId, product).stream()
                    .filter(grant -> grant.getRevokedAt() == null && grant.getUsageLimit() == null
                            && grant.getExpiresAt().isAfter(now))
                    .map(UserAccessGrant::getExpiresAt)
                    .max(Instant::compareTo)
                    .orElse(now);
        }
        Integer usageLimit = "SINGLE".equalsIgnoreCase(planType) ? 1 : null;
        grants.save(new UserAccessGrant(userId, product, startsAt,
                startsAt.plus(Duration.ofDays(durationDays)), reason, "PAYMENT", now, usageLimit, 0));
    }

    @Transactional
    public List<AccessGrantDto> list(UUID userId, String product) {
        if (!CLIENT_BOOKING.equals(product) && !LIVE_WORK_PRODUCTS.contains(product)) {
            throw ApiException.badRequest("Unsupported access product");
        }
        return grants.findByUserIdAndProductOrderByCreatedAtDesc(userId, product).stream()
                .filter(grant -> !FREE_TRIAL.equals(grant.getReason()) || freeAccessEnabled(product))
                .map(AccessGrantDto::from)
                .toList();
    }

    private boolean consumeFreeGrant(UUID userId, String product, int limit) {
        Instant now = clock.instant();
        grants.ensureFreeTrial(UUID.randomUUID(), userId, product, now,
                now.plus(Duration.ofDays(36_500)), limit);
        UserAccessGrant trial = grants.findFreeTrialForUpdate(userId, product)
                .orElseThrow(() -> new IllegalStateException("Free access grant was not created"));
        trial.setUsageLimit(limit);
        return trial.consumeUsage();
    }

    private boolean freeAccessEnabled(String product) {
        AccessPolicyService.PolicyDto policy = policies.current();
        return switch (product) {
            case CLIENT_BOOKING -> policy.clientBookingFreeEnabled();
            case LIVE_WORK_POST -> policy.liveWorkPostFreeEnabled();
            case LIVE_WORK_ACCEPT -> policy.liveWorkAcceptFreeEnabled();
            default -> false;
        };
    }
}
