package com.sahayak.admin.service;

import com.sahayak.admin.client.InternalNotificationClient;
import com.sahayak.admin.domain.NotificationAudience;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class AdminNotificationService {

    static final int BROADCAST_CHUNK_SIZE = 500;
    private static final String KIND_UPDATE = "update";

    public record BroadcastSummary(int recipients, NotificationAudience audience) {
    }

    private final InternalNotificationClient client;

    public BroadcastSummary send(NotificationAudience audience, String title, String body) {
        List<UUID> recipients = new ArrayList<>();
        for (String role : audience.roles()) {
            recipients.addAll(client.userIdsWithRole(role));
        }
        int created = 0;
        for (List<UUID> chunk : partition(recipients, BROADCAST_CHUNK_SIZE)) {
            created += client.broadcast(chunk, KIND_UPDATE, title, body).created();
        }
        return new BroadcastSummary(created, audience);
    }

    static <T> List<List<T>> partition(List<T> items, int size) {
        List<List<T>> chunks = new ArrayList<>();
        for (int start = 0; start < items.size(); start += size) {
            chunks.add(items.subList(start, Math.min(start + size, items.size())));
        }
        return chunks;
    }
}
