package com.sahayak.auth.repository;

import com.sahayak.auth.domain.OtpCode;
import com.sahayak.auth.domain.OtpPurpose;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface OtpCodeRepository extends JpaRepository<OtpCode, UUID> {

    Optional<OtpCode> findFirstByMobileAndPurposeOrderByCreatedAtDesc(String mobile, OtpPurpose purpose);
}
