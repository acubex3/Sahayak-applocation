package com.sahayak.booking.service;

import com.sahayak.booking.domain.AccessPolicy;
import com.sahayak.booking.repository.AccessPolicyRepository;
import com.sahayak.common.error.ApiException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AccessPolicyService {
    private static final int MAX_FREE_LIMIT = 1000;

    private final AccessPolicyRepository policies;

    public AccessPolicyService(AccessPolicyRepository policies) {
        this.policies = policies;
    }

    @Transactional(readOnly = true)
    public PolicyDto current() {
        return policies.findById("default").map(AccessPolicyService::toDto)
                .orElseGet(() -> toDto(AccessPolicy.defaults()));
    }

    @Transactional
    public PolicyDto configure(PolicyUpdate update) {
        validateLimit(update.clientBookingFreeLimit());
        validateLimit(update.sahayakBookingFreeLimit());
        validateLimit(update.liveWorkPostFreeLimit());
        validateLimit(update.liveWorkAcceptFreeLimit());
        AccessPolicy policy = policies.findById("default").orElseGet(AccessPolicy::defaults);
        policy.configure(update.clientBookingFreeEnabled(), update.clientBookingFreeLimit(),
                update.sahayakBookingFreeEnabled(), update.sahayakBookingFreeLimit(),
                update.liveWorkPostFreeEnabled(), update.liveWorkPostFreeLimit(),
                update.liveWorkAcceptFreeEnabled(), update.liveWorkAcceptFreeLimit());
        return toDto(policies.save(policy));
    }

    private void validateLimit(int limit) {
        if (limit < 0 || limit > MAX_FREE_LIMIT) {
            throw new ApiException(HttpStatus.BAD_REQUEST,
                    "Free access limit must be between 0 and " + MAX_FREE_LIMIT);
        }
    }

    private static PolicyDto toDto(AccessPolicy policy) {
        return new PolicyDto(policy.isClientBookingFreeEnabled(), policy.getClientBookingFreeLimit(),
                policy.isSahayakBookingFreeEnabled(), policy.getSahayakBookingFreeLimit(),
                policy.isLiveWorkPostFreeEnabled(), policy.getLiveWorkPostFreeLimit(),
                policy.isLiveWorkAcceptFreeEnabled(), policy.getLiveWorkAcceptFreeLimit());
    }

    public record PolicyDto(boolean clientBookingFreeEnabled, int clientBookingFreeLimit,
                            boolean sahayakBookingFreeEnabled, int sahayakBookingFreeLimit,
                            boolean liveWorkPostFreeEnabled, int liveWorkPostFreeLimit,
                            boolean liveWorkAcceptFreeEnabled, int liveWorkAcceptFreeLimit) {
    }

    public record PolicyUpdate(boolean clientBookingFreeEnabled, int clientBookingFreeLimit,
                               boolean sahayakBookingFreeEnabled, int sahayakBookingFreeLimit,
                               boolean liveWorkPostFreeEnabled, int liveWorkPostFreeLimit,
                               boolean liveWorkAcceptFreeEnabled, int liveWorkAcceptFreeLimit) {
    }
}
