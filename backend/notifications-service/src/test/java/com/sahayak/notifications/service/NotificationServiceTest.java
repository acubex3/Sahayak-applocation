package com.sahayak.notifications.service;

import com.sahayak.notifications.domain.DeviceTokenRepository;
import com.sahayak.notifications.domain.Notification;
import com.sahayak.notifications.domain.NotificationKind;
import com.sahayak.notifications.domain.NotificationRepository;
import com.sahayak.notifications.web.dto.NotificationDtos.BroadcastDto;
import com.sahayak.notifications.web.dto.NotificationDtos.BroadcastRequest;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class NotificationServiceTest {

    @Mock
    private NotificationRepository repository;

    @Mock
    private DeviceTokenRepository deviceTokens;

    @Mock
    private PushService pushService;

    @Test
    void broadcastCreatesOneUnreadRowPerRecipient() {
        List<UUID> userIds = List.of(UUID.randomUUID(), UUID.randomUUID(), UUID.randomUUID());
        when(repository.saveAll(anyList())).thenAnswer(invocation -> invocation.getArgument(0));

        BroadcastDto result = new NotificationService(repository, deviceTokens, pushService).broadcast(
                new BroadcastRequest(userIds, NotificationKind.UPDATE, "Maintenance", "Tonight 10pm"));

        assertEquals(3, result.created());
        ArgumentCaptor<List<Notification>> rows = ArgumentCaptor.forClass(List.class);
        verify(repository).saveAll(rows.capture());
        assertEquals(userIds, rows.getValue().stream().map(Notification::getUserId).toList());
        rows.getValue().forEach(row -> {
            assertNull(row.getBookingId());
            assertFalse(row.isRead());
            assertEquals("Maintenance", row.getTitle());
        });
    }
}
