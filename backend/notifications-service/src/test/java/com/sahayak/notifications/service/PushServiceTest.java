package com.sahayak.notifications.service;

import com.sahayak.notifications.domain.DeviceToken;
import com.sahayak.notifications.domain.DeviceTokenRepository;
import com.sahayak.notifications.domain.NotificationKind;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class PushServiceTest {

    @Mock
    private DeviceTokenRepository tokens;

    @Test
    void reportsRegisteredDevicesWhenFirebaseCredentialsAreMissing() {
        UUID userId = UUID.randomUUID();
        DeviceToken device = mock(DeviceToken.class);
        when(device.getToken()).thenReturn("registered-token");
        when(tokens.findByUserIdIn(List.of(userId))).thenReturn(List.of(device));

        PushService.DeliverySummary result = new PushService(tokens, "")
                .sendToUsers(List.of(userId), NotificationKind.UPDATE, "Title", "Message");

        assertEquals(false, result.configured());
        assertEquals(1, result.devices());
        assertEquals(0, result.delivered());
        assertEquals(0, result.failed());
    }
}
