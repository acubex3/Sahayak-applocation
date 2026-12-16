package com.sahayak.admin.service;

import com.sahayak.admin.client.InternalNotificationClient;
import com.sahayak.admin.domain.AdminNotificationBroadcast;
import com.sahayak.admin.domain.NotificationAudience;
import com.sahayak.admin.repository.AdminNotificationBroadcastRepository;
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
    private final AdminNotificationBroadcastRepository broadcasts;

    public BroadcastSummary send(NotificationAudience audience, String title, String body, String createdBy) {
        AdminNotificationBroadcast broadcast = broadcasts.saveAndFlush(
                new AdminNotificationBroadcast(audience, title, body, createdBy));
        int created = 0;
        try {
            List<UUID> recipients = new ArrayList<>();
            for (String role : audience.roles()) {
                recipients.addAll(client.userIdsWithRole(role));
            }
            for (List<UUID> chunk : partition(recipients, BROADCAST_CHUNK_SIZE)) {
                created += client.broadcast(chunk, KIND_UPDATE, title, body).created();
                broadcast.updateProgress(created);
                broadcasts.save(broadcast);
            }
            broadcast.markSent(created);
            broadcasts.save(broadcast);
            return new BroadcastSummary(created, audience);
        } catch (RuntimeException error) {
            broadcast.markFailed(created);
            broadcasts.save(broadcast);
            throw error;
        }
    }

    public List<AdminNotificationBroadcast> history() {
        return broadcasts.findTop100ByOrderByCreatedAtDesc();
    }

    static <T> List<List<T>> partition(List<T> items, int size) {
        List<List<T>> chunks = new ArrayList<>();
        for (int start = 0; start < items.size(); start += size) {
            chunks.add(items.subList(start, Math.min(start + size, items.size())));
        }
        return chunks;
    }
}
