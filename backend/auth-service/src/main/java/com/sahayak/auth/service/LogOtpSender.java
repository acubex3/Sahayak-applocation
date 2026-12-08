package com.sahayak.auth.service;

import com.sahayak.auth.config.SahayakProperties;
import com.sahayak.auth.domain.OtpPurpose;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

/**
 * Development sender. Codes are logged only when sahayak.otp.log-codes is enabled, so they never
 * reach production logs by default. Replace with an SMS gateway adapter in production.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class LogOtpSender implements OtpSender {

    private final SahayakProperties properties;

    @Override
    public void send(String mobile, OtpPurpose purpose, String code) {
        if (properties.otp().logCodes()) {
            log.warn("DEV OTP for {} ({}): {}", mobile, purpose, code);
        } else {
            log.info("OTP issued for purpose {}", purpose);
        }
    }
}
