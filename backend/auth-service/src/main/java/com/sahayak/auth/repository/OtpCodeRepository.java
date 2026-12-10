package com.sahayak.auth.repository;

import com.sahayak.auth.domain.OtpCode;
import com.sahayak.auth.domain.OtpPurpose;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

public interface OtpCodeRepository extends JpaRepository<OtpCode, UUID> {

    Optional<OtpCode> findFirstByMobileAndPurposeOrderByCreatedAtDesc(String mobile, OtpPurpose purpose);

    long countByMobileAndPurposeAndCreatedAtAfter(String mobile, OtpPurpose purpose, Instant after);

    @Modifying
    @Query("delete from OtpCode o where o.mobile = :mobile")
    void deleteByMobile(@Param("mobile") String mobile);

    @Modifying
    @Query("delete from OtpCode o where o.createdAt < :cutoff")
    int deleteCreatedBefore(@Param("cutoff") Instant cutoff);
}
