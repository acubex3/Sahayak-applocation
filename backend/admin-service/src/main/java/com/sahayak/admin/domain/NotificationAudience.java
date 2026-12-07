package com.sahayak.admin.domain;

import java.util.List;

/** Who an admin broadcast reaches. Roles are the auth-service UserRole names. */
public enum NotificationAudience {
    CUSTOMERS(List.of("CUSTOMER")),
    SAHAYAKS(List.of("SAHAYAK")),
    ALL(List.of("CUSTOMER", "SAHAYAK"));

    private final List<String> roles;

    NotificationAudience(List<String> roles) {
        this.roles = roles;
    }

    public List<String> roles() {
        return roles;
    }
}
