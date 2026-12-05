package com.sahayak.booking.service;

import com.sahayak.booking.client.NotificationClient;
import com.sahayak.booking.client.NotificationClient.Request;
import com.sahayak.booking.client.NotificationDeliveryException;
import com.sahayak.booking.domain.OutboxMessage;
import com.sahayak.booking.repository.OutboxRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;

/**
 * Delivers pending outbox rows to the notifications service. Failures are retried with exponential
 * backoff until {@link #MAX_ATTEMPTS}, and permanent failures are marked FAILED straight away.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class OutboxRelay {

    static final int MAX_ATTEMPTS = 5;
    static final int BATCH_SIZE = 20;
    static final Duration BASE_BACKOFF = Duration.ofSeconds(5);

    private final OutboxRepository outbox;
    private final NotificationClient notifications;
    private final Clock clock;

    @Scheduled(fixedDelay = 2000)
    @Transactional
    public void poll() {
        deliverDue(clock.instant());
    }

    void deliverDue(Instant now) {
        for (OutboxMessage message : outbox.lockDue(now, BATCH_SIZE)) {
            deliver(message, now);
        }
    }

    private void deliver(OutboxMessage message, Instant now) {
        try {
            notifications.deliver(new Request(message.getUserId(), message.getKind(), message.getTitle(),
                    message.getBody(), message.getBookingId()));
            message.markSent(now);
        } catch (NotificationDeliveryException ex) {
            Instant retryAt = now.plus(BASE_BACKOFF.multipliedBy(1L << message.getAttempts()));
            boolean giveUp = !ex.retryable() || message.getAttempts() + 1 >= MAX_ATTEMPTS;
            message.markFailed(ex.getMessage(), retryAt, giveUp);
            if (giveUp) {
                log.warn("Dropping {} notification for booking {} after {} attempt(s): {}",
                        message.getKind(), message.getBookingId(), message.getAttempts(), ex.getMessage());
            } else {
                log.info("{} notification for booking {} will retry at {}",
                        message.getKind(), message.getBookingId(), retryAt);
            }
        }
    }
}
