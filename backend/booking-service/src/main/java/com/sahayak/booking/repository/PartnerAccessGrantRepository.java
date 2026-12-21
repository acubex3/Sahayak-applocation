package com.sahayak.booking.repository;

import com.sahayak.booking.domain.PartnerAccessGrant;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface PartnerAccessGrantRepository extends JpaRepository<PartnerAccessGrant, UUID> {
    List<PartnerAccessGrant> findByPartnerIdOrderByCreatedAtDesc(UUID partnerId);
    Optional<PartnerAccessGrant> findByPartnerIdAndReason(UUID partnerId, String reason);

    @Modifying
    @Query(value = """
            INSERT INTO partner_access_grants
                (id, partner_id, starts_at, expires_at, reason, created_by, created_at, usage_limit, usage_count)
            VALUES
                (:id, :partner, :now, :expiresAt, 'FREE_TRIAL', 'ADMIN_POLICY', :now, :limit, 0)
            ON CONFLICT (partner_id) WHERE reason = 'FREE_TRIAL' DO NOTHING
            """, nativeQuery = true)
    void ensureFreeTrial(@Param("id") UUID id,
                         @Param("partner") UUID partnerId,
                         @Param("now") Instant now,
                         @Param("expiresAt") Instant expiresAt,
                         @Param("limit") int limit);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select g from PartnerAccessGrant g where g.partnerId = :partner and g.reason = 'FREE_TRIAL'")
    Optional<PartnerAccessGrant> findFreeTrialForUpdate(@Param("partner") UUID partnerId);

    boolean existsByPartnerIdAndRevokedAtIsNullAndStartsAtLessThanEqualAndExpiresAtGreaterThan(
            UUID partnerId, Instant startsAt, Instant expiresAt);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select g from PartnerAccessGrant g where g.partnerId = :partner and g.revokedAt is null " +
           "and g.startsAt <= :now and g.expiresAt > :now order by g.expiresAt")
    List<PartnerAccessGrant> findActiveForUpdate(@Param("partner") UUID partner, @Param("now") Instant now);

    @Query("""
            select (count(g) > 0) from PartnerAccessGrant g
            where g.partnerId = :partner and g.revokedAt is null
              and g.startsAt <= :now and g.expiresAt > :now
              and (g.usageLimit is null or g.usageCount < g.usageLimit)
            """)
    boolean existsUsableAccess(@Param("partner") UUID partner, @Param("now") Instant now);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select g from PartnerAccessGrant g where g.id = :id and g.partnerId = :partner")
    Optional<PartnerAccessGrant> findForUpdate(@Param("id") UUID id, @Param("partner") UUID partner);
}
