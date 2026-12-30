package com.sahayak.booking.service;

import com.sahayak.booking.client.NotificationClient.Kind;
import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.PartnerBlock;
import com.sahayak.booking.domain.PartnerLink;
import com.sahayak.booking.repository.BookingRepository;
import com.sahayak.booking.repository.PartnerBlockRepository;
import com.sahayak.booking.repository.PartnerLinkRepository;
import com.sahayak.booking.repository.PartnerWorkingHoursRepository;
import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.web.dto.AvailabilityDtos.CreateBlockRequest;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class AvailabilityServiceTest {

    @Test
    void holidayBlocksNewBookingsAndWarnsBothSidesOfExistingBookings() {
        UUID partnerId = UUID.randomUUID();
        UUID customerId = UUID.randomUUID();
        UUID bookingId = UUID.randomUUID();
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        LocalDate holiday = LocalDate.of(2026, 1, 3);
        var partnerLinks = mock(PartnerLinkRepository.class);
        var workingHours = mock(PartnerWorkingHoursRepository.class);
        var blocks = mock(PartnerBlockRepository.class);
        var bookings = mock(BookingRepository.class);
        var outbox = mock(OutboxService.class);
        var booking = mock(Booking.class);
        when(partnerLinks.findById(partnerId))
                .thenReturn(Optional.of(new PartnerLink(partnerId, partnerId.toString(), now)));
        when(blocks.findBySahayakIdAndBlockDateBetween(partnerId.toString(), holiday, holiday))
                .thenReturn(List.of());
        when(blocks.save(any(PartnerBlock.class))).thenAnswer(invocation -> invocation.getArgument(0));
        when(booking.getId()).thenReturn(bookingId);
        when(booking.getCustomerId()).thenReturn(customerId);
        when(booking.getReference()).thenReturn("SHY-1");
        when(booking.getSahayakName()).thenReturn("Asha");
        when(bookings.findBySahayakIdAndScheduledAtGreaterThanEqualAndScheduledAtLessThanAndStatusNotIn(
                eq(partnerId.toString()), any(Instant.class), any(Instant.class), any()))
                .thenReturn(List.of(booking));
        var service = new AvailabilityService(
                partnerLinks, workingHours, blocks, bookings, outbox, Clock.fixed(now, ZoneOffset.UTC));

        service.addBlock(new AuthUser(partnerId, "SAHAYAK"),
                new CreateBlockRequest(holiday, null, null, "Holiday"));

        verify(outbox).enqueue(eq(partnerId), eq(Kind.JOB_ALERT), anyString(), anyString(), eq(bookingId));
        verify(outbox).enqueue(eq(customerId), eq(Kind.UPDATE), anyString(), anyString(), eq(bookingId));
        verify(booking, never()).forceCancel(anyString(), any(Instant.class));

        when(blocks.findBySahayakIdAndBlockDateBetween(partnerId.toString(), holiday, holiday))
                .thenReturn(List.of(new PartnerBlock(
                        UUID.randomUUID(), partnerId.toString(), holiday, null, null, "Holiday", now)));
        assertThatThrownBy(() -> service.requireBookable(
                partnerId.toString(), holiday.atTime(10, 0).atZone(java.time.ZoneId.of("Asia/Kolkata")).toInstant()))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("on holiday");
    }

    @Test
    void addingDuplicateFullDayHolidayDoesNotRepeatConflictNotices() {
        UUID partnerId = UUID.randomUUID();
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        LocalDate holiday = LocalDate.of(2026, 1, 3);
        var partnerLinks = mock(PartnerLinkRepository.class);
        var blocks = mock(PartnerBlockRepository.class);
        var bookings = mock(BookingRepository.class);
        var outbox = mock(OutboxService.class);
        when(partnerLinks.findById(partnerId))
                .thenReturn(Optional.of(new PartnerLink(partnerId, partnerId.toString(), now)));
        when(blocks.findBySahayakIdAndBlockDateBetween(partnerId.toString(), holiday, holiday))
                .thenReturn(List.of(new PartnerBlock(
                        UUID.randomUUID(), partnerId.toString(), holiday, null, null, "Holiday", now)));
        when(blocks.save(any(PartnerBlock.class))).thenAnswer(invocation -> invocation.getArgument(0));
        var service = new AvailabilityService(
                partnerLinks, mock(PartnerWorkingHoursRepository.class), blocks,
                bookings, outbox, Clock.fixed(now, ZoneOffset.UTC));

        service.addBlock(new AuthUser(partnerId, "SAHAYAK"),
                new CreateBlockRequest(holiday, null, null, "Holiday"));

        verify(bookings, never()).findBySahayakIdAndScheduledAtGreaterThanEqualAndScheduledAtLessThanAndStatusNotIn(
                eq(partnerId.toString()), any(Instant.class), any(Instant.class), any());
        verify(outbox, never()).enqueue(any(), any(), anyString(), anyString(), any());
    }
}
