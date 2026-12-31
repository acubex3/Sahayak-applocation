package com.sahayak.booking.service;

import com.sahayak.booking.client.CatalogueClient;
import com.sahayak.booking.client.PaymentConfigClient;
import com.sahayak.booking.config.BookingProperties;
import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.domain.PartnerLink;
import com.sahayak.booking.repository.BookingLocationRepository;
import com.sahayak.booking.repository.BookingRepository;
import com.sahayak.booking.repository.PartnerLinkRepository;
import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.web.dto.BookingDtos.CreateBookingRequest;
import com.sahayak.common.error.ApiException;
import org.springframework.http.HttpStatus;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.ArgumentMatchers.any;

class PriceNegotiationTest {
    @Test
    void workerBookingResponsesMaskPendingAddressAndRevealItAfterAcceptance() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        UUID customerId = UUID.randomUUID();
        UUID partnerId = UUID.randomUUID();
        Booking booking = Booking.request("SHY-2", customerId, "Asha Rao", partnerId.toString(),
                "Partner", "Electrician", "Electrical", "Repair", "Repair a switch",
                "12 MG Road, Indiranagar, Bengaluru, Karnataka, 560038",
                now.plusSeconds(3600), 500, false, now);
        BookingRepository bookings = mock(BookingRepository.class);
        PartnerLinkRepository links = mock(PartnerLinkRepository.class);
        PartnerAccessService access = mock(PartnerAccessService.class);
        when(bookings.findById(booking.getId())).thenReturn(Optional.of(booking));
        when(links.findById(partnerId))
                .thenReturn(Optional.of(new PartnerLink(partnerId, partnerId.toString(), now)));
        BookingService service = new BookingService(bookings, links, mock(CatalogueClient.class),
                mock(OutboxService.class), mock(BookingProperties.class), Clock.fixed(now, ZoneOffset.UTC),
                mock(BookingLocationRepository.class), access,
                mock(UserAccessService.class), mock(SubscriptionExpiryFollowUpScheduler.class),
                mock(PaymentConfigClient.class), mock(PaymentService.class), mock(AvailabilityService.class));
        AuthUser partner = new AuthUser(partnerId, "SAHAYAK");

        var pending = service.get(partner, booking.getId());

        assertThat(pending.address()).isEqualTo("Approximate location");
        assertThat(pending.addressMasked()).isTrue();
        assertThat(pending.customerName()).isEqualTo("Asha");
        assertThat(pending.customerPhone()).isNull();

        AuthUser otherPartner = new AuthUser(UUID.randomUUID(), "SAHAYAK");
        assertThatThrownBy(() -> service.get(otherPartner, booking.getId()))
                .isInstanceOf(ApiException.class)
                .extracting(error -> ((ApiException) error).getStatus())
                .isEqualTo(HttpStatus.FORBIDDEN);

        service.accept(partner, booking.getId(), booking.getVersion());
        verify(access).requireAccess(partnerId);
        var accepted = service.get(partner, booking.getId());
        assertThat(accepted.address()).isEqualTo("12 MG Road, Indiranagar, Bengaluru, Karnataka, 560038");
        assertThat(accepted.addressMasked()).isFalse();
    }

    @Test
    void futureBookingCustomerDetailsUnlockAtSixAmIstOnServiceDate() {
        Instant beforeUnlock = Instant.parse("2026-01-02T00:29:59Z");
        Instant unlock = Instant.parse("2026-01-02T00:30:00Z");
        Instant scheduledAt = Instant.parse("2026-01-02T04:30:00Z");
        UUID customerId = UUID.randomUUID();
        UUID partnerId = UUID.randomUUID();
        Booking booking = Booking.request("SHY-3", customerId, "Asha Rao", partnerId.toString(),
                "Partner", "Electrician", "Electrical", "Repair", "Repair a switch",
                "12 MG Road, Bengaluru", scheduledAt, 500, false, beforeUnlock);
        booking.attachCustomerPhone("9876543210");
        booking.moveTo(BookingStatus.ACCEPTED, "Accepted by sahayak", beforeUnlock);
        booking.markAccepted(beforeUnlock);
        BookingRepository bookings = mock(BookingRepository.class);
        PartnerLinkRepository links = mock(PartnerLinkRepository.class);
        when(bookings.findById(booking.getId())).thenReturn(Optional.of(booking));
        when(links.findById(partnerId))
                .thenReturn(Optional.of(new PartnerLink(partnerId, partnerId.toString(), beforeUnlock)));
        AuthUser partner = new AuthUser(partnerId, "SAHAYAK");

        BookingService beforeService = new BookingService(
                bookings, links, mock(CatalogueClient.class), mock(OutboxService.class),
                mock(BookingProperties.class), Clock.fixed(beforeUnlock, ZoneOffset.UTC),
                mock(BookingLocationRepository.class), mock(PartnerAccessService.class),
                mock(UserAccessService.class), mock(SubscriptionExpiryFollowUpScheduler.class),
                mock(PaymentConfigClient.class), mock(PaymentService.class), mock(AvailabilityService.class));
        var masked = beforeService.get(partner, booking.getId());
        assertThat(masked.addressMasked()).isTrue();
        assertThat(masked.customerName()).isEqualTo("Asha");
        assertThat(masked.customerPhone()).isNull();

        BookingService atService = new BookingService(
                bookings, links, mock(CatalogueClient.class), mock(OutboxService.class),
                mock(BookingProperties.class), Clock.fixed(unlock, ZoneOffset.UTC),
                mock(BookingLocationRepository.class), mock(PartnerAccessService.class),
                mock(UserAccessService.class), mock(SubscriptionExpiryFollowUpScheduler.class),
                mock(PaymentConfigClient.class), mock(PaymentService.class), mock(AvailabilityService.class));
        var visible = atService.get(partner, booking.getId());
        assertThat(visible.addressMasked()).isFalse();
        assertThat(visible.customerName()).isEqualTo("Asha Rao");
        assertThat(visible.customerPhone()).isEqualTo("9876543210");
    }

    @Test
    void bookingRequiresThePriceTheCustomerReviewed() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        UUID customerId = UUID.randomUUID();
        String partnerId = UUID.randomUUID().toString();
        BookingRepository bookings = mock(BookingRepository.class);
        PartnerLinkRepository links = mock(PartnerLinkRepository.class);
        CatalogueClient catalogue = mock(CatalogueClient.class);
        when(catalogue.findSahayak(partnerId)).thenReturn(Optional.of(
                new CatalogueClient.SahayakDetail(
                        new CatalogueClient.Summary(partnerId, "Partner", "Electrician", "electrical"),
                        List.of(new CatalogueClient.Rate("Repair", "", 600)))));
        BookingService service = new BookingService(bookings, links, catalogue,
                mock(OutboxService.class), mock(BookingProperties.class), Clock.fixed(now, ZoneOffset.UTC),
                mock(BookingLocationRepository.class), mock(PartnerAccessService.class),
                mock(UserAccessService.class), mock(SubscriptionExpiryFollowUpScheduler.class),
                mock(PaymentConfigClient.class), mock(PaymentService.class), mock(AvailabilityService.class));
        AuthUser customer = new AuthUser(customerId, "CUSTOMER");

        CreateBookingRequest stale = new CreateBookingRequest("Customer", partnerId, "Repair",
                "Repair a switch", "A valid address", now.plusSeconds(3600), false, true, 500);
        assertThatThrownBy(() -> service.create(customer, stale))
                .isInstanceOf(ApiException.class).hasMessageContaining("price has changed");
        CreateBookingRequest missing = new CreateBookingRequest("Customer", partnerId, "Repair",
                "Repair a switch", "A valid address", now.plusSeconds(3600), false, true, null);
        assertThatThrownBy(() -> service.create(customer, missing))
                .isInstanceOf(ApiException.class).hasMessageContaining("confirm the service price");
        verify(bookings, never()).save(any(Booking.class));

        CreateBookingRequest current = new CreateBookingRequest("Customer", partnerId, "Repair",
                "Repair a switch", "A valid address", now.plusSeconds(3600), false, true, 600);
        assertThat(service.create(customer, current).baseAmount()).isEqualTo(600);
        verify(bookings).save(any(Booking.class));
    }

    @Test
    void onlyBookingParticipantsCanNegotiateAndOffersMustMatch() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        UUID customerId = UUID.randomUUID();
        UUID partnerId = UUID.randomUUID();
        Booking booking = Booking.request("SHY-1", customerId, "Customer", partnerId.toString(),
                "Partner", "Electrician", "Electrical", "Repair", "Repair a switch",
                "A valid address", now.plusSeconds(3600), 500, false, now);
        booking.enablePriceAgreement();
        BookingRepository bookings = mock(BookingRepository.class);
        PartnerLinkRepository links = mock(PartnerLinkRepository.class);
        when(bookings.findById(booking.getId())).thenReturn(Optional.of(booking));
        when(links.findById(partnerId)).thenReturn(Optional.of(new PartnerLink(partnerId, partnerId.toString(), now)));
        PartnerAccessService access = mock(PartnerAccessService.class);
        BookingService service = new BookingService(bookings, links, mock(CatalogueClient.class),
                mock(OutboxService.class), mock(BookingProperties.class), Clock.fixed(now, ZoneOffset.UTC),
                mock(BookingLocationRepository.class), access, mock(UserAccessService.class),
                mock(SubscriptionExpiryFollowUpScheduler.class), mock(PaymentConfigClient.class),
                mock(PaymentService.class), mock(AvailabilityService.class));
        AuthUser customer = new AuthUser(customerId, "CUSTOMER");
        AuthUser partner = new AuthUser(partnerId, "SAHAYAK");

        assertThatThrownBy(() -> service.proposePrice(new AuthUser(UUID.randomUUID(), "CUSTOMER"),
                booking.getId(), 400, 0L)).isInstanceOf(ApiException.class);
        service.proposePrice(customer, booking.getId(), 400, 0L);
        UUID offer = booking.getOfferId();
        assertThatThrownBy(() -> service.agreePrice(customer, booking.getId(), offer))
                .isInstanceOf(ApiException.class);
        assertThatThrownBy(() -> service.agreePrice(partner, booking.getId(), UUID.randomUUID()))
                .isInstanceOf(ApiException.class);
        service.agreePrice(partner, booking.getId(), offer);
        assertThat(booking.getBaseAmount()).isEqualTo(400);
        assertThat(booking.getOfferId()).isNull();
        assertThatThrownBy(() -> service.accept(partner, booking.getId(), null))
                .isInstanceOf(ApiException.class).hasMessageContaining("update the app");
        assertThat(booking.getStatus()).isEqualTo(com.sahayak.booking.domain.BookingStatus.PENDING);
        assertThatThrownBy(() -> service.linkPartner(partner, UUID.randomUUID().toString()))
                .isInstanceOf(ApiException.class);
        doThrow(ApiException.conflict("No access")).when(access).requireAccess(partnerId);
        assertThatThrownBy(() -> service.accept(partner, booking.getId(), 0L))
                .isInstanceOf(ApiException.class);
        assertThat(booking.getStatus()).isEqualTo(com.sahayak.booking.domain.BookingStatus.PENDING);
    }
}
