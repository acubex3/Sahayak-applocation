package com.sahayak.booking.service;

import com.sahayak.booking.client.NotificationClient;
import com.sahayak.booking.client.NotificationClient.Kind;
import com.sahayak.booking.domain.OutboxMessage;
import com.sahayak.booking.repository.OutboxRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.util.UUID;

/** Writes notifications into the outbox. Call it inside the booking transaction so they commit or roll back with it. */
@Service
@RequiredArgsConstructor
public class OutboxService {

    private final OutboxRepository outbox;
    private final NotificationClient notifications;
    private final Clock clock;

    public void enqueue(UUID userId, Kind kind, String title, String body, UUID bookingId) {
        if (!notifications.enabled()) {
            return;
        }
        outbox.save(new OutboxMessage(userId, kind.wire(), title, body, bookingId, clock.instant()));
    }

    public boolean notificationsEnabled() {
        return notifications.enabled();
    }
}
