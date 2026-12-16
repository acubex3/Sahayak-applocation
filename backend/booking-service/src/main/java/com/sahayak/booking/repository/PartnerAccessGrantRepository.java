package com.sahayak.booking.repository;

import com.sahayak.booking.domain.PartnerAccessGrant;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface PartnerAccessGrantRepository extends JpaRepository<PartnerAccessGrant, UUID> {
    List<PartnerAccessGrant> findByPartnerIdOrderByCreatedAtDesc(UUID partnerId);
    Optional<PartnerAccessGrant> findByPartnerIdAndReason(UUID partnerId, String reason);

    boolean existsByPartnerIdAndRevokedAtIsNullAndStartsAtLessThanEqualAndExpiresAtGreaterThan(
            UUID partnerId, Instant startsAt, Instant expiresAt);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select g from PartnerAccessGrant g where g.partnerId = :partner and g.revokedAt is null " +
           "and g.startsAt <= :now and g.expiresAt > :now order by g.expiresAt")
    List<PartnerAccessGrant> findActiveForUpdate(@Param("partner") UUID partner, @Param("now") Instant now);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select g from PartnerAccessGrant g where g.id = :id and g.partnerId = :partner")
    Optional<PartnerAccessGrant> findForUpdate(@Param("id") UUID id, @Param("partner") UUID partner);
}
