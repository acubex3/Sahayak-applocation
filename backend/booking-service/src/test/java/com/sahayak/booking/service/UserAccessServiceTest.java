package com.sahayak.booking.service;

import com.sahayak.booking.domain.UserAccessGrant;
import com.sahayak.booking.repository.UserAccessGrantRepository;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class UserAccessServiceTest {

    @Test
    void allowsThreeFreeLiveWorkAcceptancesThenRequiresSubscription() {
        UUID userId = UUID.randomUUID();
        Instant now = Instant.parse("2026-01-01T00:00:00Z");
        UserAccessGrant freeTrial = new UserAccessGrant(userId, UserAccessService.LIVE_WORK_ACCEPT,
                now, now.plus(Duration.ofDays(36_500)), "FREE_TRIAL", "POLICY", now, 3, 0);
        UserAccessGrantRepository grants = mock(UserAccessGrantRepository.class);
        AccessPolicyService policies = mock(AccessPolicyService.class);
        when(grants.findActiveForUpdate(userId, UserAccessService.LIVE_WORK_ACCEPT, now)).thenReturn(List.of());
        when(grants.findFreeTrialForUpdate(userId, UserAccessService.LIVE_WORK_ACCEPT))
                .thenReturn(Optional.of(freeTrial));
        when(policies.current()).thenReturn(new AccessPolicyService.PolicyDto(
                false, 3, false, 3, false, 0, true, 3));
        UserAccessService service = new UserAccessService(
                grants, policies, Clock.fixed(now, ZoneOffset.UTC));

        assertTrue(service.consumeLiveWorkAccess(userId, UserAccessService.LIVE_WORK_ACCEPT));
        assertTrue(service.consumeLiveWorkAccess(userId, UserAccessService.LIVE_WORK_ACCEPT));
        assertTrue(service.consumeLiveWorkAccess(userId, UserAccessService.LIVE_WORK_ACCEPT));
        assertThrows(ApiException.class,
                () -> service.consumeLiveWorkAccess(userId, UserAccessService.LIVE_WORK_ACCEPT));
    }
}
