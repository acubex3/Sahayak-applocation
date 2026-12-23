package com.sahayak.booking.service;

import com.sahayak.booking.domain.PartnerAccessGrant;
import com.sahayak.booking.domain.AccessPolicy;
import com.sahayak.booking.repository.AccessPolicyRepository;
import com.sahayak.booking.repository.PartnerAccessGrantRepository;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.*;

class PartnerAccessServiceTest {

    @Test
    void defaultPolicyGrantsThreeFreeLiveWorkAcceptancesPerAccount() {
        AccessPolicy policy = AccessPolicy.defaults();

        assertThat(policy.isSahayakBookingFreeEnabled()).isTrue();
        assertThat(policy.getSahayakBookingFreeLimit()).isEqualTo(3);
        assertThat(policy.isLiveWorkAcceptFreeEnabled()).isTrue();
        assertThat(policy.getLiveWorkAcceptFreeLimit()).isEqualTo(3);
    }
    @Test
    void grantRequiresFutureExpiryAndCanBeRevoked() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        UUID partner = UUID.randomUUID();
        PartnerAccessGrantRepository repository = mock(PartnerAccessGrantRepository.class);
        when(repository.save(any())).thenAnswer(i -> i.getArgument(0));
        PartnerAccessService service = service(repository, now, false, 0);
        assertThatThrownBy(() -> service.grant(partner, now, null, "admin"))
                .isInstanceOf(ApiException.class);
        var dto = service.grant(partner, now.plusSeconds(3600), "", "admin");
        assertThat(dto.reason()).isNull();
        PartnerAccessGrant grant = new PartnerAccessGrant(partner, now.plusSeconds(3600), null, "admin", now);
        when(repository.findForUpdate(dto.id(), partner)).thenReturn(Optional.of(grant));
        assertThat(service.revoke(partner, dto.id(), "admin").revokedAt()).isEqualTo(now);
    }

    @Test
    void freeAcceptancesRequireAnAdminEnabledQuota() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        UUID partner = UUID.randomUUID();
        PartnerAccessGrantRepository repository = mock(PartnerAccessGrantRepository.class);
        PartnerAccessService disabledService = service(repository, now, false, 3);
        when(repository.findActiveForUpdate(partner, now)).thenReturn(List.of());
        assertThatThrownBy(() -> disabledService.requireAccess(partner))
                .isInstanceOf(ApiException.class);
        verify(repository, never()).ensureFreeTrial(any(), any(), any(), any(), anyInt());

        PartnerAccessService enabledService = service(repository, now, true, 2);
        PartnerAccessGrant trial = PartnerAccessGrant.freeTrial(partner, now.plusSeconds(3600), now);
        when(repository.findActiveForUpdate(partner, now)).thenReturn(List.of(trial));
        when(repository.findFreeTrialForUpdate(partner)).thenReturn(Optional.of(trial));

        enabledService.requireAccess(partner);
        enabledService.requireAccess(partner);

        assertThat(trial.getUsageCount()).isEqualTo(2);
        assertThatThrownBy(() -> enabledService.requireAccess(partner))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("subscription is required");
    }

    @Test
    void activePaidAccessDoesNotConsumeFreeTrial() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        UUID partner = UUID.randomUUID();
        PartnerAccessGrantRepository repository = mock(PartnerAccessGrantRepository.class);
        PartnerAccessService service = service(repository, now, false, 0);
        when(repository.findActiveForUpdate(partner, now)).thenReturn(
                List.of(new PartnerAccessGrant(partner, now.plusSeconds(3600), null, "admin", now)));

        service.requireAccess(partner);

        verify(repository, never()).ensureFreeTrial(any(), any(), any(), any(), anyInt());
    }

    @Test
    void paidSinglePlanGrantsOneLongLivedBookingCredit() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        UUID partner = UUID.randomUUID();
        UUID paymentOrder = UUID.randomUUID();
        PartnerAccessGrantRepository repository = mock(PartnerAccessGrantRepository.class);
        when(repository.findByPartnerIdAndReason(
                partner, "SUBSCRIPTION:SINGLE:" + paymentOrder)).thenReturn(Optional.empty());
        when(repository.findByPartnerIdOrderByCreatedAtDesc(partner)).thenReturn(List.of());
        when(repository.save(any())).thenAnswer(invocation -> invocation.getArgument(0));
        PartnerAccessService service = service(repository, now, false, 0);

        var grant = service.grantPaidSubscription(partner, "SINGLE", paymentOrder, 36_500);

        assertThat(grant.usageLimit()).isEqualTo(1);
        assertThat(grant.usageCount()).isZero();
        assertThat(grant.expiresAt()).isEqualTo(now.plus(Duration.ofDays(36_500)));
    }

    @Test
    void singleBookingCreditCannotBeUsedMoreThanOnce() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        UUID partner = UUID.randomUUID();
        PartnerAccessGrantRepository repository = mock(PartnerAccessGrantRepository.class);
        PartnerAccessGrant credit = new PartnerAccessGrant(partner, now,
                now.plus(Duration.ofDays(36_500)), "SUBSCRIPTION:SINGLE:payment", "PAYMENT", now, 1, 0);
        PartnerAccessGrant usedTrial = PartnerAccessGrant.freeTrial(partner, now.plusSeconds(3600), now);
        usedTrial.consumeUsage();
        usedTrial.consumeUsage();
        usedTrial.consumeUsage();
        when(repository.findActiveForUpdate(partner, now)).thenReturn(List.of(credit, usedTrial));
        when(repository.findFreeTrialForUpdate(partner)).thenReturn(Optional.of(usedTrial));
        PartnerAccessService service = service(repository, now, true, 3);

        service.requireAccess(partner);

        assertThat(credit.getUsageCount()).isEqualTo(1);
        assertThatThrownBy(() -> service.requireAccess(partner))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("subscription is required");
    }

    @Test
    void unusedCreditsDoNotDelayARecurringSubscription() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        UUID partner = UUID.randomUUID();
        UUID paymentOrder = UUID.randomUUID();
        PartnerAccessGrantRepository repository = mock(PartnerAccessGrantRepository.class);
        PartnerAccessGrant credit = new PartnerAccessGrant(partner, now,
                now.plus(Duration.ofDays(36_500)), "SUBSCRIPTION:SINGLE:previous", "PAYMENT", now, 1, 0);
        when(repository.findByPartnerIdAndReason(
                partner, "SUBSCRIPTION:WEEKLY:" + paymentOrder)).thenReturn(Optional.empty());
        when(repository.findByPartnerIdOrderByCreatedAtDesc(partner)).thenReturn(List.of(credit));
        when(repository.save(any())).thenAnswer(invocation -> invocation.getArgument(0));
        PartnerAccessService service = service(repository, now, false, 0);

        var grant = service.grantPaidSubscription(partner, "WEEKLY", paymentOrder, 7);

        assertThat(grant.startsAt()).isEqualTo(now);
        assertThat(grant.expiresAt()).isEqualTo(now.plus(Duration.ofDays(7)));
        assertThat(grant.usageLimit()).isNull();
    }

    private static PartnerAccessService service(
            PartnerAccessGrantRepository grants,
            Instant now,
            boolean freeEnabled,
            int freeLimit) {
        AccessPolicy policy = AccessPolicy.defaults();
        policy.configure(false, 3, freeEnabled, freeLimit, false, 0, false, 0);
        AccessPolicyRepository policyRepository = mock(AccessPolicyRepository.class);
        when(policyRepository.findById("default")).thenReturn(Optional.of(policy));
        return new PartnerAccessService(
                grants,
                new AccessPolicyService(policyRepository),
                Clock.fixed(now, ZoneOffset.UTC));
    }
}
