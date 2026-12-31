package com.sahayak.booking.service;

import com.sahayak.booking.client.NotificationClient.Kind;
import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.repository.BookingRepository;
import org.junit.jupiter.api.Test;
import org.springframework.data.domain.Pageable;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.UUID;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.contains;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class BookingReminderSchedulerTest {

    @Test
    void queuesCustomerReminderForAcceptedBookingInsideFiveHourWindow() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        UUID customerId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        Booking booking = mock(Booking.class);
        when(booking.getScheduledAt()).thenReturn(Instant.parse("2026-01-01T12:00:00Z"));
        when(booking.getCustomerId()).thenReturn(customerId);
        when(booking.getSahayakName()).thenReturn("Asha");
        when(booking.getId()).thenReturn(bookingId);
        BookingRepository bookings = mock(BookingRepository.class);
        OutboxService outbox = mock(OutboxService.class);
        when(outbox.notificationsEnabled()).thenReturn(true);
        when(bookings.findDueCustomerReminders(
                eq(BookingStatus.ACCEPTED), eq(now), eq(now.plus(BookingReminderScheduler.REMINDER_LEAD)),
                any(Pageable.class))).thenReturn(List.of(booking));
        var scheduler = new BookingReminderScheduler(bookings, outbox, Clock.fixed(now, ZoneOffset.UTC));

        scheduler.poll();

        verify(outbox).enqueue(eq(customerId), eq(Kind.UPDATE), eq("Upcoming booking reminder"),
                contains("today at 5:30 PM"), eq(bookingId));
        verify(booking).markCustomerReminderSent(now);
    }
}
