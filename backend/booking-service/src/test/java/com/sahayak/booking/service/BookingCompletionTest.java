package com.sahayak.booking.service;

import com.sahayak.booking.client.CatalogueClient;
import com.sahayak.booking.config.BookingProperties;
import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.domain.PartnerLink;
import com.sahayak.booking.repository.BookingLocationRepository;
import com.sahayak.booking.repository.BookingRepository;
import com.sahayak.booking.repository.PartnerBlockRepository;
import com.sahayak.booking.repository.PartnerLinkRepository;
import com.sahayak.booking.repository.PartnerWorkingHoursRepository;
import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.web.dto.BookingDtos.CompletionRequest;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class BookingCompletionTest {

    @Test
    void completionCanBeSubmittedWithAnEmptyOrMissingWorkDescription() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");

        for (String description : new String[]{"", "  ", null}) {
            UUID customerId = UUID.randomUUID();
            UUID partnerId = UUID.randomUUID();
            Booking booking = Booking.request("SHY-1", customerId, "Customer", partnerId.toString(),
                    "Partner", "Electrician", "Electrical", "Repair", "Repair a switch",
                    "A valid address", now.plusSeconds(3600), 500, false, now);
            booking.moveTo(BookingStatus.ACCEPTED, "accepted", now);
            booking.moveTo(BookingStatus.ON_THE_WAY, "on the way", now);
            booking.moveTo(BookingStatus.ARRIVED, "arrived", now);
            booking.moveTo(BookingStatus.START_OTP_VERIFIED, "start OTP verified", now);
            booking.moveTo(BookingStatus.IN_PROGRESS, "work started", now);

            BookingRepository bookings = mock(BookingRepository.class);
            PartnerLinkRepository links = mock(PartnerLinkRepository.class);
            when(bookings.findById(booking.getId())).thenReturn(Optional.of(booking));
            when(links.findById(partnerId))
                    .thenReturn(Optional.of(new PartnerLink(partnerId, partnerId.toString(), now)));
            BookingService service = new BookingService(
                    bookings,
                    links,
                    mock(CatalogueClient.class),
                    mock(OutboxService.class),
                    mock(BookingProperties.class),
                    Clock.fixed(now, ZoneOffset.UTC),
                    mock(BookingLocationRepository.class),
                    mock(PartnerAccessService.class),
                    mock(UserAccessService.class),
                    mock(SubscriptionExpiryFollowUpScheduler.class),
                    mock(PaymentService.class),
                    mock(PartnerWorkingHoursRepository.class),
                    mock(PartnerBlockRepository.class));

            var result = service.submitCompletion(
                    new AuthUser(partnerId, "SAHAYAK"),
                    booking.getId(),
                    new CompletionRequest(description, 500, List.of(), null, 0));

            assertThat(result.status()).isEqualTo(BookingStatus.COMPLETION_SUBMITTED);
            assertThat(result.completion().workDescription()).isEmpty();
        }
    }
}
