package com.sahayak.booking.service;

import com.sahayak.booking.client.NotificationClient.Kind;
import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.SubscriptionExpiryFollowUp;
import com.sahayak.booking.repository.SubscriptionExpiryFollowUpRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.UUID;

@Slf4j
@Component
@RequiredArgsConstructor
public class SubscriptionExpiryFollowUpScheduler {

    static final Duration DELAY = Duration.ofMinutes(5);
    static final Duration BASE_BACKOFF = Duration.ofSeconds(30);
    static final int MAX_ATTEMPTS = 5;
    static final int BATCH_SIZE = 20;
    private static final String TITLE = "Your recent Sahayak is currently unavailable.";
    private static final String BODY = "Your recent Sahayak is currently unavailable for future bookings because their subscription has expired. "
            + "Don't worry! You can continue booking other verified Sahayaks anytime.";

    private final SubscriptionExpiryFollowUpRepository followUps;
    private final PartnerAccessService partnerAccess;
    private final OutboxService outbox;
    private final Clock clock;

    public void schedule(Booking booking, Instant completedAt) {
        followUps.save(new SubscriptionExpiryFollowUp(
                booking.getId(),
                booking.getCustomerId(),
                booking.getSahayakId(),
                completedAt,
                completedAt.plus(DELAY)));
    }

    @Scheduled(fixedDelay = 5000)
    @Transactional
    public void poll() {
        Instant now = clock.instant();
        for (SubscriptionExpiryFollowUp followUp : followUps.lockDue(now, BATCH_SIZE)) {
            if (!outbox.notificationsEnabled()) {
                retryOrFail(followUp, "Notification delivery is not configured", now);
                continue;
            }
            if (partnerAccess.hasActiveAccess(UUID.fromString(followUp.getSahayakId()))) {
                followUp.markSuppressed(now);
                continue;
            }
            outbox.enqueue(followUp.getCustomerId(), Kind.UPDATE, TITLE, BODY, followUp.getBookingId());
            followUp.markQueued(now);
        }
    }

    private void retryOrFail(SubscriptionExpiryFollowUp followUp, String error, Instant now) {
        int nextAttempt = followUp.getAttempts() + 1;
        boolean giveUp = nextAttempt >= MAX_ATTEMPTS;
        Instant retryAt = now.plus(BASE_BACKOFF.multipliedBy(1L << followUp.getAttempts()));
        followUp.markFailed(error, retryAt, giveUp, now);
        if (giveUp) {
            log.error("Could not queue subscription-expiry follow-up for booking {} after {} attempts: {}",
                    followUp.getBookingId(), followUp.getAttempts(), error);
        } else {
            log.warn("Subscription-expiry follow-up for booking {} will retry at {}: {}",
                    followUp.getBookingId(), retryAt, error);
        }
    }
}
