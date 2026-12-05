package com.sahayak.auth.service;

import com.sahayak.auth.domain.OtpPurpose;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

/**
 * Development sender: writes the OTP to the log. Replace with an SMS gateway adapter in production.
 */
@Slf4j
@Component
public class LogOtpSender implements OtpSender {

    @Override
    public void send(String mobile, OtpPurpose purpose, String code) {
        log.warn("DEV OTP for {} ({}): {}", mobile, purpose, code);
    }
}
