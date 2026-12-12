package com.sahayak.livejobs.security;

import java.util.UUID;

public record AuthUser(UUID id, String role) {
    public boolean isCustomer() {
        return "CUSTOMER".equals(role);
    }

    public boolean isPartner() {
        return "SAHAYAK".equals(role);
    }
}
