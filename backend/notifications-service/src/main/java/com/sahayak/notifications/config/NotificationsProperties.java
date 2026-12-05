package com.sahayak.notifications.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "sahayak")
public record NotificationsProperties(Jwt jwt, Internal internal) {

    public record Jwt(String secret) {
    }

    public record Internal(String token) {
    }
}
