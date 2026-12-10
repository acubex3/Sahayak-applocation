package com.sahayak.auth.service;

import com.sahayak.auth.config.SahayakProperties;
import com.sahayak.auth.domain.OtpCode;
import com.sahayak.auth.domain.OtpPurpose;
import com.sahayak.auth.repository.OtpCodeRepository;
import com.sahayak.common.error.ApiException;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.Duration;
import java.time.Instant;

@Service
@RequiredArgsConstructor
public class OtpService {

    private final OtpCodeRepository otpCodes;
    private final OtpSender otpSender;
    private final PasswordEncoder passwordEncoder;
    private final SahayakProperties properties;
    private final SecureRandom random = new SecureRandom();

    private static final Duration RESEND_COOLDOWN = Duration.ofSeconds(30);
    private static final Duration SEND_WINDOW = Duration.ofHours(1);
    private static final int MAX_SENDS_PER_WINDOW = 5;

    @Transactional
    public void send(String mobile, OtpPurpose purpose) {
        Instant now = Instant.now();
        otpCodes.findFirstByMobileAndPurposeOrderByCreatedAtDesc(mobile, purpose)
                .filter(last -> last.getCreatedAt().isAfter(now.minus(RESEND_COOLDOWN)))
                .ifPresent(last -> {
                    throw new ApiException(HttpStatus.TOO_MANY_REQUESTS,
                            "Please wait a few seconds before requesting another OTP.");
                });
        if (otpCodes.countByMobileAndPurposeAndCreatedAtAfter(mobile, purpose, now.minus(SEND_WINDOW))
                >= MAX_SENDS_PER_WINDOW) {
            throw new ApiException(HttpStatus.TOO_MANY_REQUESTS,
                    "Too many OTP requests. Please try again in an hour.");
        }
        String code = String.format("%04d", random.nextInt(10_000));
        Instant expiresAt = Instant.now().plus(properties.otp().ttl());
        otpCodes.save(new OtpCode(mobile, purpose, passwordEncoder.encode(code), expiresAt));
        otpSender.send(mobile, purpose, code);
    }

    /** noRollbackFor keeps failed-attempt counts when the exception is thrown. */
    @Transactional(noRollbackFor = ApiException.class)
    public void verify(String mobile, OtpPurpose purpose, String code) {
        OtpCode otp = otpCodes.findFirstByMobileAndPurposeOrderByCreatedAtDesc(mobile, purpose)
                .filter(candidate -> !candidate.isConsumed())
                .orElseThrow(() -> ApiException.badRequest("No active OTP. Please request a new one."));

        Instant now = Instant.now();
        if (otp.isExpired(now)) {
            throw ApiException.badRequest("OTP has expired. Please request a new one.");
        }
        if (otp.getAttempts() >= properties.otp().maxAttempts()) {
            throw ApiException.badRequest("Too many incorrect attempts. Please request a new OTP.");
        }
        if (!passwordEncoder.matches(code, otp.getCodeHash())) {
            otp.recordFailedAttempt();
            throw ApiException.badRequest("Incorrect OTP");
        }
        otp.consume(now);
    }
}
