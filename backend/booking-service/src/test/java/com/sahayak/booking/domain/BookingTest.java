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
