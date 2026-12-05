package com.sahayak.auth.service;

import com.sahayak.auth.domain.OtpPurpose;

public interface OtpSender {

    void send(String mobile, OtpPurpose purpose, String code);
}
