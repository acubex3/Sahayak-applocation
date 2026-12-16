package com.sahayak.livejobs.service;

import com.sahayak.common.error.ApiException;
import com.sahayak.livejobs.client.AppRuntimeConfigClient;
import com.sahayak.livejobs.client.BookingAccessClient;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class LiveJobAccessGuardTest {

    private final AppRuntimeConfigClient appConfig = mock(AppRuntimeConfigClient.class);
    private final BookingAccessClient bookingAccess = mock(BookingAccessClient.class);
    private final Clock clock = Clock.fixed(
            Instant.parse("2025-01-15T12:00:00Z"), ZoneOffset.UTC);
    private final LiveJobAccessGuard guard =
            new LiveJobAccessGuard(appConfig, bookingAccess, clock);

    @BeforeEach
    void setUp() {
        when(appConfig.liveJobAccess()).thenReturn(
                new AppRuntimeConfigClient.LiveJobAccessConfig(
                        true, null, false, false, null, null, null, null));
    }

    @Test
    void freeAccessAllowsPostingWithoutSubscriptionLookup() {
        assertThat(guard.requireCanPost(UUID.randomUUID())).isFalse();

        verify(bookingAccess, never()).hasActiveAccess(org.mockito.ArgumentMatchers.any());
    }

    @Test
    void activePromotionAllowsPostingWhenFreePostingIsDisabled() {
        when(appConfig.liveJobAccess()).thenReturn(
                new AppRuntimeConfigClient.LiveJobAccessConfig(
                        false, null, false, true, "FREE_ACCESS", null,
                        "2025-01-01", "2025-01-31"));

        assertThat(guard.requireCanPost(UUID.randomUUID())).isTrue();

        verify(bookingAccess, never()).hasActiveAccess(org.mockito.ArgumentMatchers.any());
    }

    @Test
    void subscriptionRequiredChecksTheServerSideAccessGrant() {
        UUID userId = UUID.randomUUID();
        when(appConfig.liveJobAccess()).thenReturn(
                new AppRuntimeConfigClient.LiveJobAccessConfig(
                        false, null, true, false, null, null, null, null));
        when(bookingAccess.hasActiveAccess(userId)).thenReturn(true);

        assertThat(guard.requireCanPost(userId)).isFalse();

        verify(bookingAccess).hasActiveAccess(userId);
    }

    @Test
    void subscriptionRequiredRejectsUsersWithoutAnActiveGrant() {
        UUID userId = UUID.randomUUID();
        when(appConfig.liveJobAccess()).thenReturn(
                new AppRuntimeConfigClient.LiveJobAccessConfig(
                        false, null, true, false, null, null, null, null));
        when(bookingAccess.hasActiveAccess(userId)).thenReturn(false);

        assertThatThrownBy(() -> guard.requireCanPost(userId))
                .isInstanceOf(ApiException.class);
    }

    @Test
    void paidPostingDoesNotPublishBeforePaymentIsConfigured() {
        when(appConfig.liveJobAccess()).thenReturn(
                new AppRuntimeConfigClient.LiveJobAccessConfig(
                        false, 100, false, false, null, null, null, null));

        assertThatThrownBy(() -> guard.requireCanPost(UUID.randomUUID()))
                .isInstanceOf(ApiException.class)
                .satisfies(error -> assertThat(((ApiException) error).getStatus())
                        .isEqualTo(org.springframework.http.HttpStatus.PAYMENT_REQUIRED));
    }
}
