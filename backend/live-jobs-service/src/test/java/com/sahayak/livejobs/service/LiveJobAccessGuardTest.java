package com.sahayak.livejobs.service;

import com.sahayak.livejobs.client.BookingAccessClient;
import org.junit.jupiter.api.Test;

import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class LiveJobAccessGuardTest {

    private final BookingAccessClient bookingAccess = mock(BookingAccessClient.class);
    private final LiveJobAccessGuard guard = new LiveJobAccessGuard(bookingAccess);

    @Test
    void postingConsumesPostingAccessForThisUser() {
        UUID userId = UUID.randomUUID();
        when(bookingAccess.consumeLiveWorkAccess(userId, "LIVE_WORK_POST")).thenReturn(true);

        assertThat(guard.requireCanPost(userId)).isTrue();

        verify(bookingAccess).consumeLiveWorkAccess(userId, "LIVE_WORK_POST");
    }

    @Test
    void acceptingConsumesAcceptAccessIndependently() {
        UUID userId = UUID.randomUUID();
        when(bookingAccess.consumeLiveWorkAccess(userId, "LIVE_WORK_ACCEPT")).thenReturn(false);

        assertThat(guard.requireCanAccept(userId)).isFalse();

        verify(bookingAccess).consumeLiveWorkAccess(userId, "LIVE_WORK_ACCEPT");
    }
}
