package com.sahayak.booking.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "sahayak")
public record BookingProperties(Jwt jwt, Catalogue catalogue, Notifications notifications, Otp otp) {

    public record Jwt(String secret) {
    }

    public record Catalogue(String baseUrl) {
    }

    /** A blank internal token disables notification delivery. */
    public record Notifications(String baseUrl, String internalToken) {
    }

    public record Otp(int ttlMinutes, int maxAttempts) {
    }
}
