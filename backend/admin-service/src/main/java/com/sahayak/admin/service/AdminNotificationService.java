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

    public record BroadcastSummary(int recipients, NotificationAudience audience, boolean pushConfigured,
                                   int pushDevices, int pushSent, int pushFailed) {
    }

    private final InternalNotificationClient client;
    private final AdminNotificationBroadcastRepository broadcasts;

    public BroadcastSummary send(NotificationAudience audience, String title, String body, String createdBy) {
        AdminNotificationBroadcast broadcast = broadcasts.saveAndFlush(
                new AdminNotificationBroadcast(audience, title, body, createdBy));
        int created = 0;
        int pushDevices = 0;
        int pushSent = 0;
        int pushFailed = 0;
        boolean pushConfigured = true;
        boolean broadcastAttempted = false;
        try {
            List<UUID> recipients = new ArrayList<>();
            for (String role : audience.roles()) {
                recipients.addAll(client.userIdsWithRole(role));
            }
            for (List<UUID> chunk : partition(recipients, BROADCAST_CHUNK_SIZE)) {
                InternalNotificationClient.BroadcastResult result =
                        client.broadcast(chunk, KIND_UPDATE, title, body);
                broadcastAttempted = true;
                created += result.created();
                pushConfigured &= result.pushConfigured();
                pushDevices += result.pushDevices();
                pushSent += result.pushSent();
                pushFailed += result.pushFailed();
                broadcast.updateProgress(created, pushConfigured, pushDevices, pushSent, pushFailed);
                broadcasts.save(broadcast);
            }
            if (!broadcastAttempted) pushConfigured = false;
            broadcast.markSent(created, pushConfigured, pushDevices, pushSent, pushFailed);
            broadcasts.save(broadcast);
            return new BroadcastSummary(created, audience, pushConfigured, pushDevices, pushSent, pushFailed);
        } catch (RuntimeException error) {
            broadcast.markFailed(created, pushConfigured, pushDevices, pushSent, pushFailed);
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
