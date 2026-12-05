package com.sahayak.booking.domain;

import com.fasterxml.jackson.annotation.JsonValue;

import java.util.EnumSet;
import java.util.Map;
import java.util.Set;

/**
 * Booking lifecycle. The wire value matches the Flutter {@code BookingStatus} names.
 */
public enum BookingStatus {
    PENDING("pending"),
    ACCEPTED("accepted"),
    ON_THE_WAY("onTheWay"),
    ARRIVED("arrived"),
    START_OTP_VERIFIED("startOtpVerified"),
    IN_PROGRESS("inProgress"),
    COMPLETION_SUBMITTED("completionSubmitted"),
    COMPLETION_OTP_VERIFIED("completionOtpVerified"),
    COMPLETED("completed"),
    DECLINED("declined"),
    CANCELLED("cancelled");

    private static final Map<BookingStatus, Set<BookingStatus>> TRANSITIONS = Map.of(
            PENDING, EnumSet.of(ACCEPTED, DECLINED, CANCELLED),
            ACCEPTED, EnumSet.of(ON_THE_WAY, CANCELLED),
            ON_THE_WAY, EnumSet.of(ARRIVED, CANCELLED),
            ARRIVED, EnumSet.of(START_OTP_VERIFIED, CANCELLED),
            START_OTP_VERIFIED, EnumSet.of(IN_PROGRESS),
            IN_PROGRESS, EnumSet.of(COMPLETION_SUBMITTED),
            COMPLETION_SUBMITTED, EnumSet.of(COMPLETION_OTP_VERIFIED),
            COMPLETION_OTP_VERIFIED, EnumSet.of(COMPLETED));

    private final String wireValue;

    BookingStatus(String wireValue) {
        this.wireValue = wireValue;
    }

    @JsonValue
    public String wireValue() {
        return wireValue;
    }

    public boolean canMoveTo(BookingStatus next) {
        return TRANSITIONS.getOrDefault(this, Set.of()).contains(next);
    }
}
