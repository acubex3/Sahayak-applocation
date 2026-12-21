package com.sahayak.admin.service;

import com.sahayak.admin.client.InternalNotificationClient;
import com.sahayak.admin.client.InternalNotificationClient.BroadcastResult;
import com.sahayak.admin.domain.AdminNotificationBroadcast;
import com.sahayak.admin.domain.NotificationAudience;
import com.sahayak.admin.repository.AdminNotificationBroadcastRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.UUID;
import java.util.stream.IntStream;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class AdminNotificationServiceTest {

    @Mock
    private InternalNotificationClient client;

    @Mock
    private AdminNotificationBroadcastRepository broadcasts;

    @Test
    void allAudienceQueriesBothRolesAndSendsInChunksOf500() {
        when(broadcasts.saveAndFlush(any())).thenAnswer(invocation -> invocation.getArgument(0));
        when(broadcasts.save(any())).thenAnswer(invocation -> invocation.getArgument(0));
        when(client.userIdsWithRole("CUSTOMER")).thenReturn(ids(700));
        when(client.userIdsWithRole("SAHAYAK")).thenReturn(ids(300));
        when(client.broadcast(anyList(), anyString(), anyString(), anyString()))
                .thenAnswer(invocation -> {
                    int count = ((List<?>) invocation.getArgument(0)).size();
                    return new BroadcastResult(count, true, count, count, 0);
                });

        var summary = new AdminNotificationService(client, broadcasts)
                .send(NotificationAudience.ALL, "Hi", "Body", "admin@example.com");

        assertEquals(1000, summary.recipients());
        assertEquals(NotificationAudience.ALL, summary.audience());
        assertEquals(true, summary.pushConfigured());
        assertEquals(1000, summary.pushDevices());
        assertEquals(1000, summary.pushSent());
        assertEquals(0, summary.pushFailed());
        ArgumentCaptor<List<UUID>> chunks = ArgumentCaptor.forClass(List.class);
        verify(client, times(2)).broadcast(chunks.capture(), eq("update"), eq("Hi"), eq("Body"));
        assertEquals(500, chunks.getAllValues().get(0).size());
        assertEquals(500, chunks.getAllValues().get(1).size());
        ArgumentCaptor<AdminNotificationBroadcast> saved = ArgumentCaptor.forClass(AdminNotificationBroadcast.class);
        verify(broadcasts).saveAndFlush(saved.capture());
        verify(broadcasts, times(3)).save(saved.capture());
        assertEquals("SENT", saved.getValue().getStatus());
        assertEquals(1000, saved.getValue().getRecipients());
    }

    @Test
    void emptyAudienceSkipsBroadcast() {
        when(broadcasts.saveAndFlush(any())).thenAnswer(invocation -> invocation.getArgument(0));
        when(broadcasts.save(any())).thenAnswer(invocation -> invocation.getArgument(0));
        when(client.userIdsWithRole(any())).thenReturn(List.of());

        var summary = new AdminNotificationService(client, broadcasts)
                .send(NotificationAudience.SAHAYAKS, "Hi", "Body", "admin@example.com");

        assertEquals(0, summary.recipients());
        assertEquals(false, summary.pushConfigured());
        verify(client, never()).broadcast(any(), any(), any(), any());
    }

    @Test
    void recordsFailedBroadcastWhenRecipientDeliveryFails() {
        when(broadcasts.saveAndFlush(any())).thenAnswer(invocation -> invocation.getArgument(0));
        when(broadcasts.save(any())).thenAnswer(invocation -> invocation.getArgument(0));
        when(client.userIdsWithRole("CUSTOMER")).thenReturn(ids(1));
        when(client.broadcast(anyList(), anyString(), anyString(), anyString()))
                .thenThrow(new IllegalStateException("notification service unavailable"));

        var service = new AdminNotificationService(client, broadcasts);
        org.junit.jupiter.api.Assertions.assertThrows(
                IllegalStateException.class,
                () -> service.send(NotificationAudience.CUSTOMERS, "Hi", "Body", "admin@example.com"));

        ArgumentCaptor<AdminNotificationBroadcast> saved = ArgumentCaptor.forClass(AdminNotificationBroadcast.class);
        verify(broadcasts).saveAndFlush(saved.capture());
        verify(broadcasts).save(saved.capture());
        assertEquals("FAILED", saved.getValue().getStatus());
        assertEquals(0, saved.getValue().getRecipients());
    }

    @Test
    void partitionKeepsRemainderInLastChunk() {
        List<List<Integer>> chunks = AdminNotificationService.partition(
                IntStream.range(0, 1201).boxed().toList(), 500);
        assertEquals(3, chunks.size());
        assertEquals(201, chunks.get(2).size());
    }

    private static List<UUID> ids(int count) {
        return IntStream.range(0, count).mapToObj(i -> UUID.randomUUID()).toList();
    }
}
