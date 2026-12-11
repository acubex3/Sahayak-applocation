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
    public void sendToUsers(Collection<UUID> userIds, String title, String body) {
        if (messaging == null || userIds.isEmpty()) {
            return;
        }
        List<String> recipients = tokens.findByUserIdIn(userIds).stream().map(DeviceToken::getToken).toList();
        for (int from = 0; from < recipients.size(); from += MAX_TOKENS_PER_BATCH) {
            List<String> batch = recipients.subList(from, Math.min(from + MAX_TOKENS_PER_BATCH, recipients.size()));
            sendBatch(batch, title, body);
        }
    }

    private void sendBatch(List<String> batch, String title, String body) {
        MulticastMessage message = MulticastMessage.builder()
                .addAllTokens(batch)
                .setNotification(Notification.builder().setTitle(title).setBody(body).build())
                .setAndroidConfig(AndroidConfig.builder()
                        .setPriority(AndroidConfig.Priority.HIGH)
                        .setTtl(24L * 60 * 60 * 1000)
                        .setNotification(AndroidNotification.builder()
                                .setChannelId("sahayak_updates")
                                .setSound("default")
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
        } catch (FirebaseMessagingException e) {
            log.error("Push batch failed", e);
        }
    }
}
