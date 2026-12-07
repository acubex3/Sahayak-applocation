package com.sahayak.admin.service;

import com.sahayak.admin.client.InternalNotificationClient;
import com.sahayak.admin.client.InternalNotificationClient.BroadcastResult;
import com.sahayak.admin.domain.NotificationAudience;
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

    @Test
    void allAudienceQueriesBothRolesAndSendsInChunksOf500() {
        when(client.userIdsWithRole("CUSTOMER")).thenReturn(ids(700));
        when(client.userIdsWithRole("SAHAYAK")).thenReturn(ids(300));
        when(client.broadcast(anyList(), anyString(), anyString(), anyString()))
                .thenAnswer(invocation -> new BroadcastResult(((List<?>) invocation.getArgument(0)).size()));

        var summary = new AdminNotificationService(client).send(NotificationAudience.ALL, "Hi", "Body");

        assertEquals(1000, summary.recipients());
        assertEquals(NotificationAudience.ALL, summary.audience());
        ArgumentCaptor<List<UUID>> chunks = ArgumentCaptor.forClass(List.class);
        verify(client, times(2)).broadcast(chunks.capture(), eq("update"), eq("Hi"), eq("Body"));
        assertEquals(500, chunks.getAllValues().get(0).size());
        assertEquals(500, chunks.getAllValues().get(1).size());
    }

    @Test
    void emptyAudienceSkipsBroadcast() {
        when(client.userIdsWithRole(any())).thenReturn(List.of());

        var summary = new AdminNotificationService(client).send(NotificationAudience.SAHAYAKS, "Hi", "Body");

        assertEquals(0, summary.recipients());
        verify(client, never()).broadcast(any(), any(), any(), any());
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
