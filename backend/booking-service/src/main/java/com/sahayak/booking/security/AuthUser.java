package com.sahayak.booking.security;

import java.util.UUID;

/**
 * The authenticated caller, taken from a verified access token.
 * {@code role} is either CUSTOMER or SAHAYAK, matching the auth-service role claim.
 */
public record AuthUser(UUID id, String role) {

    public boolean isCustomer() {
        return "CUSTOMER".equals(role);
    }

    public boolean isPartner() {
        return "SAHAYAK".equals(role);
    }
}
