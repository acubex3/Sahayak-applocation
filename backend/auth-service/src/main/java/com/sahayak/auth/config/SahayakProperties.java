package com.sahayak.auth.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.time.Duration;

@ConfigurationProperties(prefix = "sahayak")
public record SahayakProperties(Jwt jwt, Otp otp, Account account, Storage storage, Google google,
                                Downstream downstream) {

    public record Jwt(String secret, Duration accessTtl, Duration refreshTtl) {
    }

    /** logCodes is for local development only; production must keep it false. */
    public record Otp(Duration ttl, int maxAttempts, boolean logCodes) {
    }

    /** Base URLs and shared token used to erase personal data held by other services. */
    public record Downstream(String bookingUrl, String notificationsUrl) {
    }

    public record Account(Duration deletionGracePeriod) {
    }

    public record Storage(String uploadDir) {
    }

    /** clientId is the public OAuth client ID that Google ID tokens must be issued for. */
    public record Google(String clientId) {
    }
}
