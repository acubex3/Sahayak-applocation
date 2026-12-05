package com.sahayak.notifications.domain;

import com.fasterxml.jackson.annotation.JsonValue;
import com.sahayak.common.error.ApiException;

import java.util.Arrays;

/**
 * Notification categories. The wire values match the Flutter NotificationKind names.
 */
public enum NotificationKind {
    BOOKING("booking"),
    UPDATE("update"),
    JOB_ALERT("jobAlert"),
    COMMISSION("commission");

    private final String wire;

    NotificationKind(String wire) {
        this.wire = wire;
    }

    @JsonValue
    public String wire() {
        return wire;
    }

    public static NotificationKind fromWire(String value) {
        return Arrays.stream(values())
                .filter(k -> k.wire.equals(value))
                .findFirst()
                .orElseThrow(() -> ApiException.badRequest("Unknown notification kind: " + value));
    }
}
