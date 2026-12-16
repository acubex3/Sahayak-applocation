package com.sahayak.booking.service;

import com.sahayak.booking.client.NotificationClient.Kind;
import com.sahayak.booking.domain.SubscriptionExpiryFollowUp;
import com.sahayak.booking.repository.SubscriptionExpiryFollowUpRepository;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class SubscriptionExpiryFollowUpSchedulerTest {

    private static final Instant NOW = Instant.parse("2025-01-01T10:05:00Z");
    private static final String TITLE = "Your recent Sahayak is currently unavailable.";
    private static final String BODY = "Your recent Sahayak is currently unavailable for future bookings because their subscription has expired. "
            + "Don't worry! You can continue booking other verified Sahayaks anytime.";

    private final SubscriptionExpiryFollowUpRepository followUps =
            mock(SubscriptionExpiryFollowUpRepository.class);
    private final PartnerAccessService partnerAccess = mock(PartnerAccessService.class);
    private final OutboxService outbox = mock(OutboxService.class);
    private final SubscriptionExpiryFollowUpScheduler scheduler =
            new SubscriptionExpiryFollowUpScheduler(followUps, partnerAccess, outbox,
                    Clock.fixed(NOW, ZoneOffset.UTC));

    @Test
    void queuesOneNotificationWhenWorkerAccessHasExpired() {
        UUID bookingId = UUID.randomUUID();
        UUID customerId = UUID.randomUUID();
        UUID partnerId = UUID.randomUUID();
        SubscriptionExpiryFollowUp followUp = new SubscriptionExpiryFollowUp(
                bookingId, customerId, partnerId.toString(), NOW.minus(SubscriptionExpiryFollowUpScheduler.DELAY), NOW);
        when(followUps.lockDue(NOW, SubscriptionExpiryFollowUpScheduler.BATCH_SIZE))
                .thenReturn(List.of(followUp));
        when(outbox.notificationsEnabled()).thenReturn(true);
        when(partnerAccess.hasActiveAccess(partnerId)).thenReturn(false);

        scheduler.poll();

        verify(outbox).enqueue(customerId, Kind.UPDATE, TITLE, BODY, bookingId);
        assertEquals(SubscriptionExpiryFollowUp.Status.QUEUED, followUp.getStatus());
        assertEquals(NOW, followUp.getProcessedAt());
    }

    @Test
    void suppressesNotificationWhenWorkerRenewedBeforeTheDelayElapsed() {
        UUID partnerId = UUID.randomUUID();
        SubscriptionExpiryFollowUp followUp = new SubscriptionExpiryFollowUp(
                UUID.randomUUID(), UUID.randomUUID(), partnerId.toString(),
                NOW.minus(SubscriptionExpiryFollowUpScheduler.DELAY), NOW);
        when(followUps.lockDue(NOW, SubscriptionExpiryFollowUpScheduler.BATCH_SIZE))
                .thenReturn(List.of(followUp));
        when(outbox.notificationsEnabled()).thenReturn(true);
        when(partnerAccess.hasActiveAccess(partnerId)).thenReturn(true);

        scheduler.poll();

        assertEquals(SubscriptionExpiryFollowUp.Status.SUPPRESSED, followUp.getStatus());
        assertEquals(NOW, followUp.getProcessedAt());
    }

    @Test
    void retriesWhenNotificationDeliveryIsNotConfigured() {
        SubscriptionExpiryFollowUp followUp = new SubscriptionExpiryFollowUp(
                UUID.randomUUID(), UUID.randomUUID(), UUID.randomUUID().toString(),
                NOW.minus(SubscriptionExpiryFollowUpScheduler.DELAY), NOW);
        when(followUps.lockDue(NOW, SubscriptionExpiryFollowUpScheduler.BATCH_SIZE))
                .thenReturn(List.of(followUp));
        when(outbox.notificationsEnabled()).thenReturn(false);

        scheduler.poll();

        assertEquals(SubscriptionExpiryFollowUp.Status.PENDING, followUp.getStatus());
        assertEquals(1, followUp.getAttempts());
        assertEquals(NOW.plus(SubscriptionExpiryFollowUpScheduler.BASE_BACKOFF),
                followUp.getNextAttemptAt());
    }
}
