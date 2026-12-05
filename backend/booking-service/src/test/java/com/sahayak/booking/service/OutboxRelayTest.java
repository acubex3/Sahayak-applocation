package com.sahayak.booking.service;

import com.sahayak.booking.client.NotificationClient;
import com.sahayak.booking.client.NotificationDeliveryException;
import com.sahayak.booking.domain.OutboxMessage;
import com.sahayak.booking.domain.OutboxMessage.Status;
import com.sahayak.booking.repository.OutboxRepository;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.doNothing;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class OutboxRelayTest {

    private static final Instant NOW = Instant.parse("2025-01-01T10:00:00Z");

    private final OutboxRepository outbox = mock(OutboxRepository.class);
    private final NotificationClient notifications = mock(NotificationClient.class);
    private final OutboxRelay relay = new OutboxRelay(outbox, notifications, Clock.fixed(NOW, ZoneOffset.UTC));
    private final OutboxMessage message = new OutboxMessage(UUID.randomUUID(), "booking", "t", "b", UUID.randomUUID(), NOW);

    OutboxRelayTest() {
        when(outbox.lockDue(any(), anyInt())).thenReturn(List.of(message));
    }

    @Test
    void deliveredMessageIsMarkedSent() {
        doNothing().when(notifications).deliver(any());

        relay.deliverDue(NOW);

        assertEquals(Status.SENT, message.getStatus());
        assertEquals(NOW, message.getSentAt());
    }

    @Test
    void transientFailureIsRescheduledWithBackoff() {
        doThrow(new NotificationDeliveryException(true, "down", null)).when(notifications).deliver(any());

        relay.deliverDue(NOW);

        assertEquals(Status.PENDING, message.getStatus());
        assertEquals(1, message.getAttempts());
        assertEquals(NOW.plus(OutboxRelay.BASE_BACKOFF), message.getNextAttemptAt());
    }

    @Test
    void permanentFailureIsFailedImmediately() {
        doThrow(new NotificationDeliveryException(false, "401 Unauthorized", null)).when(notifications).deliver(any());

        relay.deliverDue(NOW);

        assertEquals(Status.FAILED, message.getStatus());
    }

    @Test
    void transientFailureGivesUpAfterMaxAttempts() {
        doThrow(new NotificationDeliveryException(true, "down", null)).when(notifications).deliver(any());

        for (int i = 0; i < OutboxRelay.MAX_ATTEMPTS; i++) {
            relay.deliverDue(NOW);
        }

        assertEquals(Status.FAILED, message.getStatus());
        assertEquals(OutboxRelay.MAX_ATTEMPTS, message.getAttempts());
    }
}
