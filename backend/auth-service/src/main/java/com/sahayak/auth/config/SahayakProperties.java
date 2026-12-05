package com.sahayak.auth.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.time.Duration;

@ConfigurationProperties(prefix = "sahayak")
public record SahayakProperties(Jwt jwt, Otp otp, Account account, Storage storage) {

    public record Jwt(String secret, Duration accessTtl, Duration refreshTtl) {
    }

    public record Otp(Duration ttl, int maxAttempts) {
    }

    public record Account(Duration deletionGracePeriod) {
    }

    public record Storage(String uploadDir) {
    }
}
