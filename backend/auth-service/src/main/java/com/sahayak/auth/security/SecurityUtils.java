package com.sahayak.auth.security;

import org.springframework.security.core.Authentication;

import java.util.UUID;

public final class SecurityUtils {

    private SecurityUtils() {
    }

    public static UUID currentUserId(Authentication authentication) {
        return UUID.fromString(authentication.getName());
    }
}
