package com.sahayak.admin.domain;

import com.sahayak.common.error.ApiException;

import java.util.Arrays;

/** Staff workspaces. The wire value is what the portal and the database store. */
public enum AdminWorkspace {
    SUPER_ADMIN("super_admin"),
    HELP_SUPPORT("help_support"),
    BOOKING_MANAGER("booking_manager"),
    VERIFICATION_EXEC("verification_exec"),
    REFUND_MANAGER("refund_manager"),
    TECHNICAL_MANAGER("technical_manager"),
    CRM("crm"),
    OPERATIONS_MANAGER("operations_manager");

    private final String wire;

    AdminWorkspace(String wire) {
        this.wire = wire;
    }

    public String wire() {
        return wire;
    }

    public static AdminWorkspace fromWire(String value) {
        return Arrays.stream(values())
                .filter(w -> w.wire.equals(value))
                .findFirst()
                .orElseThrow(() -> ApiException.badRequest("Unknown workspace: " + value));
    }
}
