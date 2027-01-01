package com.sahayak.notifications.service;

import com.sahayak.common.error.ApiException;
import com.sahayak.notifications.domain.DeviceTokenRepository;
import com.sahayak.notifications.domain.Notification;
import com.sahayak.notifications.domain.NotificationKind;
import com.sahayak.notifications.domain.NotificationRepository;
import com.sahayak.notifications.web.dto.NotificationDtos.BroadcastDto;
import com.sahayak.notifications.web.dto.NotificationDtos.BroadcastRequest;
import com.sahayak.notifications.web.dto.NotificationDtos.CreateNotificationRequest;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.ArgumentMatchers.anyCollection;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.never;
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
        when(pushService.sendToUsers(
                anyCollection(), any(NotificationKind.class), anyString(), anyString()))
                .thenReturn(new PushService.DeliverySummary(true, 2, 1, 1));

        BroadcastDto result = new NotificationService(repository, deviceTokens, pushService).broadcast(
                new BroadcastRequest(userIds, NotificationKind.UPDATE, "Maintenance", "Tonight 10pm"));

        assertEquals(3, result.created());
        assertEquals(true, result.pushConfigured());
        assertEquals(2, result.pushDevices());
        assertEquals(1, result.pushSent());
        assertEquals(1, result.pushFailed());
        ArgumentCaptor<List<Notification>> rows = ArgumentCaptor.forClass(List.class);
        verify(repository).saveAll(rows.capture());
        assertEquals(userIds, rows.getValue().stream().map(Notification::getUserId).toList());
        verify(pushService).sendToUsers(
                userIds, NotificationKind.UPDATE, "Maintenance", "Tonight 10pm");
        rows.getValue().forEach(row -> {
            assertNull(row.getBookingId());
            assertFalse(row.isRead());
            assertEquals("Maintenance", row.getTitle());
        });
    }

    @Test
    void routesJobAlertKindToPushService() {
        UUID userId = UUID.randomUUID();
        when(repository.save(any(Notification.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));
        UUID bookingId = UUID.randomUUID();
        CreateNotificationRequest request = new CreateNotificationRequest(
                userId,
                NotificationKind.JOB_ALERT,
                "New booking request",
                "A booking is waiting for your response",
                bookingId);

        new NotificationService(repository, deviceTokens, pushService).create(request);

        verify(pushService).sendToUsers(
                List.of(userId),
                NotificationKind.JOB_ALERT,
                "New booking request",
                "A booking is waiting for your response",
                bookingId);
    }

    @Test
    void deletesOnlyTheSignedInUsersNotification() {
        UUID userId = UUID.randomUUID();
        Notification notification = new Notification(
                userId, NotificationKind.UPDATE, "Update", "Body", null, java.time.Instant.now());
        when(repository.findByIdAndUserId(notification.getId(), userId))
                .thenReturn(Optional.of(notification));

        new NotificationService(repository, deviceTokens, pushService)
                .delete(userId, notification.getId());

        verify(repository).delete(notification);
    }

    @Test
    void cannotDeleteAnotherUsersNotification() {
        UUID userId = UUID.randomUUID();
        UUID notificationId = UUID.randomUUID();
        when(repository.findByIdAndUserId(notificationId, userId)).thenReturn(Optional.empty());

        assertThrows(ApiException.class, () ->
                new NotificationService(repository, deviceTokens, pushService)
                        .delete(userId, notificationId));

        verify(repository, never()).delete(any(Notification.class));
    }
}
