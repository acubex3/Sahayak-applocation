package com.sahayak.booking.domain;

import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import static com.sahayak.booking.domain.Booking.OtpKind.COMPLETION;
import static com.sahayak.booking.domain.Booking.OtpKind.START;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class BookingTest {

    private static final Instant NOW = Instant.parse("2025-01-10T10:00:00Z");
    private static final int MAX_ATTEMPTS = 5;

    @Test
    void rejectsSkippingStraightToInProgress() {
        Booking booking = newBooking();

        assertThatThrownBy(() -> booking.moveTo(BookingStatus.IN_PROGRESS, "skip", NOW))
                .isInstanceOfSatisfying(ApiException.class,
                        ex -> assertThat(ex.getStatus()).isEqualTo(HttpStatus.CONFLICT));
    }

    @Test
    void locksStartOtpAfterMaxWrongAttemptsEvenWithCorrectCode() {
        Booking booking = arrivedBooking("4321");

        for (int i = 0; i < MAX_ATTEMPTS; i++) {
            assertThatThrownBy(() -> booking.verifyOtp(START, "0000", NOW, MAX_ATTEMPTS))
                    .isInstanceOfSatisfying(ApiException.class,
                            ex -> assertThat(ex.getStatus()).isEqualTo(HttpStatus.BAD_REQUEST));
        }

        assertThatThrownBy(() -> booking.verifyOtp(START, "4321", NOW, MAX_ATTEMPTS))
                .isInstanceOfSatisfying(ApiException.class,
                        ex -> assertThat(ex.getStatus()).isEqualTo(HttpStatus.CONFLICT));
    }

    @Test
    void rejectsExpiredCompletionOtp() {
        Booking booking = arrivedBooking("1111");
        booking.issueOtp(COMPLETION, "2222", NOW.plusSeconds(900), NOW);

        assertThatThrownBy(() -> booking.verifyOtp(COMPLETION, "2222", NOW.plusSeconds(901), MAX_ATTEMPTS))
                .isInstanceOfSatisfying(ApiException.class,
                        ex -> assertThat(ex.getStatus()).isEqualTo(HttpStatus.CONFLICT));
    }

    @Test
    void completionTotalIncludesServiceMaterialsAndCharges() {
        Booking booking = newBooking();

        booking.submitCompletion("Replaced a faulty switch", 1000,
                List.of(new MaterialLine("Wire", 250)), "Extra check", 100, NOW);

        assertThat(booking.completionTotal()).isEqualTo(1350L);
    }

    @Test
    void counteroffersRequireOtherPartyAndMatchingOffer() {
        Booking booking = newBooking();
        booking.enablePriceAgreement();
        booking.proposePrice("CUSTOMER", 400, NOW);
        UUID firstOffer = booking.getOfferId();
        assertThatThrownBy(() -> booking.agreePrice("CUSTOMER", firstOffer, NOW))
                .isInstanceOf(ApiException.class);
        assertThatThrownBy(() -> booking.checkPriceForAcceptance(0L))
                .isInstanceOf(ApiException.class);

        booking.proposePrice("SAHAYAK", 450, NOW);
        assertThatThrownBy(() -> booking.agreePrice("CUSTOMER", firstOffer, NOW))
                .isInstanceOf(ApiException.class);
        booking.agreePrice("CUSTOMER", booking.getOfferId(), NOW);
        assertThat(booking.getBaseAmount()).isEqualTo(450);
        assertThat(booking.getOfferId()).isNull();
        assertThatThrownBy(() -> booking.checkPriceForAcceptance(null))
                .isInstanceOf(ApiException.class);
        booking.checkPriceForAcceptance(0L);
    }

    @Test
    void agreedPriceCannotBeChangedOnCompletion() {
        Booking booking = newBooking();
        booking.enablePriceAgreement();
        assertThatThrownBy(() -> booking.submitCompletion("Fixed the problem", 600,
                List.of(), null, 0, NOW)).isInstanceOf(ApiException.class);
        assertThatThrownBy(() -> booking.submitCompletion("Fixed the problem", 500,
                List.of(), "Extra", 1, NOW)).isInstanceOf(ApiException.class);
        booking.submitCompletion("Fixed the problem", 500, List.of(new MaterialLine("Wire", 100)),
                null, 0, NOW);
        assertThat(booking.completionTotal()).isEqualTo(600);
    }

    @Test
    void negotiationCannotChangeAcceptedOrLegacyBookings() {
        Booking legacy = newBooking();
        assertThatThrownBy(() -> legacy.proposePrice("CUSTOMER", 100, NOW))
                .isInstanceOf(ApiException.class);
        Booking accepted = newBooking();
        accepted.enablePriceAgreement();
        accepted.moveTo(BookingStatus.ACCEPTED, "accepted", NOW);
        assertThatThrownBy(() -> accepted.proposePrice("SAHAYAK", 100, NOW))
                .isInstanceOf(ApiException.class);
    }

    private static Booking newBooking() {
        return Booking.request("SHY-2025-0001", UUID.randomUUID(), "Asha", "sahayak-1",
                "Ravi", "Electrician", "Home repair", "Fan installation",
                "Ceiling fan needs installing in the bedroom", "12 Park Street",
                NOW.plusSeconds(3600), 500, false, NOW);
    }

    private static Booking arrivedBooking(String startCode) {
        Booking booking = newBooking();
        booking.moveTo(BookingStatus.ACCEPTED, "accepted", NOW);
        booking.moveTo(BookingStatus.ON_THE_WAY, "on the way", NOW);
        booking.moveTo(BookingStatus.ARRIVED, "arrived", NOW);
        booking.issueOtp(START, startCode, NOW.plusSeconds(900), NOW);
        return booking;
    }
}
