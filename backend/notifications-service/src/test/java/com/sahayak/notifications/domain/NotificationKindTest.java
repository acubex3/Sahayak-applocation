package com.sahayak.notifications.domain;

import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class NotificationKindTest {

    @Test
    void parsesCamelCaseWireValues() {
        assertEquals(NotificationKind.JOB_ALERT, NotificationKind.fromWire("jobAlert"));
        assertEquals(NotificationKind.COMMISSION, NotificationKind.fromWire("commission"));
    }

    @Test
    void rejectsUnknownKind() {
        assertThrows(ApiException.class, () -> NotificationKind.fromWire("JOB_ALERT"));
    }
}
