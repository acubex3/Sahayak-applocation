package com.sahayak.booking.service;

import com.sahayak.booking.client.NotificationClient.Kind;
import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.repository.BookingRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.Locale;

@Component
@RequiredArgsConstructor
public class BookingReminderScheduler {

    static final Duration REMINDER_LEAD = Duration.ofHours(5);
    static final int BATCH_SIZE = 20;
    private static final ZoneId IST = ZoneId.of("Asia/Kolkata");
    private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("h:mm a", Locale.ENGLISH);
    private static final DateTimeFormatter DATE = DateTimeFormatter.ofPattern("d MMM", Locale.ENGLISH);

    private final BookingRepository bookings;
    private final OutboxService outbox;
    private final Clock clock;

    @Scheduled(fixedDelay = 30_000)
    @Transactional
    public void poll() {
        if (!outbox.notificationsEnabled()) {
            return;
        }
        Instant now = clock.instant();
        for (Booking booking : bookings.findDueCustomerReminders(
                BookingStatus.ACCEPTED, now, now.plus(REMINDER_LEAD), PageRequest.of(0, BATCH_SIZE))) {
            var scheduled = booking.getScheduledAt().atZone(IST);
            String date = scheduled.toLocalDate().equals(now.atZone(IST).toLocalDate())
                    ? "today"
                    : "on " + DATE.format(scheduled);
            outbox.enqueue(booking.getCustomerId(), Kind.UPDATE, "Upcoming booking reminder",
                    "Your booking with " + booking.getSahayakName() + " is scheduled " + date + " at "
                            + TIME.format(scheduled) + ". Please be ready.",
                    booking.getId());
            booking.markCustomerReminderSent(now);
        }
    }
}
