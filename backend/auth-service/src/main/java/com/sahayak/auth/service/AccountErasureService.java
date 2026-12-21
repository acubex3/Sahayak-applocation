package com.sahayak.auth.service;

import com.sahayak.auth.config.SahayakProperties;
import com.sahayak.auth.domain.User;
import com.sahayak.auth.domain.UserRole;
import com.sahayak.auth.repository.OtpCodeRepository;
import com.sahayak.auth.repository.UserRepository;
import com.sahayak.common.error.ApiException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpHeaders;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.client.RestClient;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Erases personal data once a deletion request passes the grace period (DPDP Act s.8(7)).
 * Other services are erased first; the local account is only erased after they succeed, so a failed
 * call is retried on the next run instead of leaving orphaned personal data.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class AccountErasureService {

    private static final String TOKEN_HEADER = "X-Internal-Token";
    private static final String PRIVATE_PREFIX = "private:";
    private static final Duration OTP_RETENTION = Duration.ofDays(1);

    private final UserRepository users;
    private final OtpCodeRepository otpCodes;
    private final SahayakProperties properties;
    private final RestClient restClient = RestClient.create();

    @Value("${sahayak.internal.token}")
    private String internalToken;

    @Scheduled(cron = "${sahayak.account.erasure-cron:0 30 2 * * *}")
    public void runScheduledErasure() {
        purgeExpiredOtps();
        Instant cutoff = Instant.now().minus(properties.account().deletionGracePeriod());
        List<User> due = users.findByDeletionRequestedAtBeforeAndErasedAtIsNull(cutoff);
        for (User user : due) {
            try {
                eraseUser(user.getId());
            } catch (RuntimeException e) {
                log.error("Erasure failed for account {}; it will be retried on the next run", user.getId(), e);
            }
        }
    }

    @Transactional
    public void purgeExpiredOtps() {
        int removed = otpCodes.deleteCreatedBefore(Instant.now().minus(OTP_RETENTION));
        if (removed > 0) {
            log.info("Purged {} expired OTP records", removed);
        }
    }

    /** Idempotent: safe to call again if a previous run stopped part-way. */
    @Transactional
    public void eraseUser(UUID userId) {
        User user = users.findById(userId).orElse(null);
        if (user == null || user.isErased() || user.getDeletionRequestedAt() == null) {
            return;
        }
        erasePersonalData(user);
    }

    @Transactional
    public void eraseImmediately(UUID userId, UserRole expectedRole) {
        User user = users.findById(userId)
                .filter(account -> account.getRole() == expectedRole)
                .orElseThrow(() -> ApiException.notFound("Account not found"));
        if (user.isErased()) return;
        erasePersonalData(user);
    }

    private void erasePersonalData(User user) {
        UUID userId = user.getId();
        callErase(properties.downstream().bookingUrl() + "/internal/v1/users/" + userId + "/erase");
        callErase(properties.downstream().notificationsUrl()
                + "/internal/v1/notifications/users/" + userId + "/erase");

        if (user.getMobile() != null) {
            otpCodes.deleteByMobile(user.getMobile());
        }
        deleteStoredFile(user.getIdProofUrl(), PRIVATE_PREFIX, privateDocumentDirectory());
        deleteStoredFile(user.getPhotoUrl(), "/uploads/", uploadDirectory());

        user.erase(Instant.now());
        log.info("Erased personal data for account {}", userId);
    }

    private void callErase(String url) {
        restClient.post()
                .uri(url)
                .header(TOKEN_HEADER, internalToken)
                .retrieve()
                .toBodilessEntity();
    }

    private void deleteStoredFile(String reference, String prefix, Path directory) {
        if (reference == null || !reference.startsWith(prefix)) {
            return;
        }
        String fileName = reference.substring(prefix.length());
        if (fileName.isBlank() || fileName.contains("/") || fileName.contains("\\")) {
            return;
        }
        try {
            Files.deleteIfExists(directory.resolve(fileName));
        } catch (IOException e) {
            throw new IllegalStateException("Could not delete stored file " + fileName, e);
        }
    }

    private Path uploadDirectory() {
        return Path.of(properties.storage().uploadDir()).toAbsolutePath().normalize();
    }

    private Path privateDocumentDirectory() {
        return uploadDirectory().resolveSibling("private-documents");
    }
}
