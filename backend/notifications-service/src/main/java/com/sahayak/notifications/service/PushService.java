package com.sahayak.notifications.service;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.AndroidConfig;
import com.google.firebase.messaging.AndroidNotification;
import com.google.firebase.messaging.BatchResponse;
import com.google.firebase.messaging.FirebaseMessaging;
import com.google.firebase.messaging.FirebaseMessagingException;
import com.google.firebase.messaging.MessagingErrorCode;
import com.google.firebase.messaging.MulticastMessage;
import com.google.firebase.messaging.Notification;
import com.google.firebase.messaging.SendResponse;
import com.sahayak.notifications.domain.DeviceToken;
import com.sahayak.notifications.domain.DeviceTokenRepository;
import com.sahayak.notifications.domain.NotificationKind;
import jakarta.annotation.PostConstruct;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Collection;
import java.util.List;
import java.util.UUID;

@Service
public class PushService {

    private static final Logger log = LoggerFactory.getLogger(PushService.class);
    private static final int MAX_TOKENS_PER_BATCH = 500;
    private static final String UPDATES_CHANNEL = "sahayak_updates";
    private static final String BOOKING_ALERT_CHANNEL = "sahayak_booking_alerts_v3";
    private static final String BOOKING_ALERT_SOUND = "incoming_booking";

    public record DeliverySummary(boolean configured, int devices, int delivered, int failed) {
    }

    private record BatchSummary(int delivered, int failed) {
    }

    private final DeviceTokenRepository tokens;
    private final String serviceAccountFile;
    private FirebaseMessaging messaging;

    public PushService(DeviceTokenRepository tokens,
                       @Value("${sahayak.fcm.service-account-file:}") String serviceAccountFile) {
        this.tokens = tokens;
        this.serviceAccountFile = serviceAccountFile;
    }

    @PostConstruct
    void init() {
        if (serviceAccountFile == null || serviceAccountFile.isBlank()) {
            log.info("Push delivery disabled: FCM_SERVICE_ACCOUNT_FILE is not set");
            return;
        }
        try (InputStream in = new FileInputStream(serviceAccountFile)) {
            FirebaseOptions options = FirebaseOptions.builder()
                    .setCredentials(GoogleCredentials.fromStream(in))
                    .build();
            FirebaseApp app = FirebaseApp.getApps().isEmpty()
                    ? FirebaseApp.initializeApp(options)
                    : FirebaseApp.getInstance();
            messaging = FirebaseMessaging.getInstance(app);
            log.info("Push delivery enabled");
        } catch (IOException e) {
            log.error("Push delivery disabled: cannot read service account file", e);
        }
    }

    @Transactional
    public void register(UUID userId, String token, String platform) {
        Instant now = Instant.now();
        tokens.findById(token).ifPresentOrElse(
                existing -> existing.reassignTo(userId, platform, now),
                () -> tokens.save(new DeviceToken(token, userId, platform, now)));
    }

    @Transactional
    public void unregister(UUID userId, String token) {
        tokens.deleteByTokenAndUserId(token, userId);
    }

    /** Best-effort: failures are logged and never fail the caller's transaction. */
    @Transactional
    public DeliverySummary sendToUsers(
            Collection<UUID> userIds, NotificationKind kind, String title, String body) {
        return sendToUsers(userIds, kind, title, body, null);
    }

    public DeliverySummary sendToUsers(
            Collection<UUID> userIds, NotificationKind kind, String title, String body,
            UUID bookingId) {
        if (userIds.isEmpty()) return new DeliverySummary(messaging != null, 0, 0, 0);
        List<String> recipients = tokens.findByUserIdIn(userIds).stream().map(DeviceToken::getToken).toList();
        if (messaging == null) {
            return new DeliverySummary(false, recipients.size(), 0, 0);
        }
        int delivered = 0;
        int failed = 0;
        for (int from = 0; from < recipients.size(); from += MAX_TOKENS_PER_BATCH) {
            List<String> batch = recipients.subList(from, Math.min(from + MAX_TOKENS_PER_BATCH, recipients.size()));
            BatchSummary result = sendBatch(batch, kind, title, body, bookingId);
            delivered += result.delivered();
            failed += result.failed();
        }
        return new DeliverySummary(true, recipients.size(), delivered, failed);
    }

    private BatchSummary sendBatch(List<String> batch, NotificationKind kind, String title, String body,
                                   UUID bookingId) {
        boolean bookingAlert = kind == NotificationKind.JOB_ALERT;
        java.util.Map<String, String> data = new java.util.HashMap<>();
        data.put("kind", kind.wire());
        if (bookingId != null) data.put("bookingId", bookingId.toString());
        MulticastMessage message = MulticastMessage.builder()
                .addAllTokens(batch)
                .setNotification(Notification.builder().setTitle(title).setBody(body).build())
                .putAllData(data)
                .setAndroidConfig(AndroidConfig.builder()
                        .setPriority(AndroidConfig.Priority.HIGH)
                        .setTtl(24L * 60 * 60 * 1000)
                        .setNotification(AndroidNotification.builder()
                                .setChannelId(bookingAlert ? BOOKING_ALERT_CHANNEL : UPDATES_CHANNEL)
                                .setSound(bookingAlert ? BOOKING_ALERT_SOUND : "default")
                                .setIcon("ic_stat_sahayak")
                                .setColor("#0B5D2E")
                                .setPriority(AndroidNotification.Priority.HIGH)
                                .build())
                        .build())
                .build();
        try {
            BatchResponse response = messaging.sendEachForMulticast(message);
            List<String> stale = new ArrayList<>();
            List<SendResponse> results = response.getResponses();
            for (int i = 0; i < results.size(); i++) {
                SendResponse result = results.get(i);
                if (!result.isSuccessful() && result.getException() != null
                        && result.getException().getMessagingErrorCode() == MessagingErrorCode.UNREGISTERED) {
                    stale.add(batch.get(i));
                }
            }
            if (!stale.isEmpty()) {
                tokens.deleteAllById(stale);
            }
            if (response.getFailureCount() > 0) {
                log.warn("Push delivered to {} of {} devices", response.getSuccessCount(), batch.size());
            }
            return new BatchSummary(response.getSuccessCount(), response.getFailureCount());
        } catch (FirebaseMessagingException e) {
            log.error("Push batch failed", e);
            return new BatchSummary(0, batch.size());
        }
    }
}
