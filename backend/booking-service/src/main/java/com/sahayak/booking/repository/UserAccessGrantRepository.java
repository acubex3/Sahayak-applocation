package com.sahayak.booking.repository;

import com.sahayak.booking.domain.UserAccessGrant;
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

public interface UserAccessGrantRepository extends JpaRepository<UserAccessGrant, UUID> {
    Optional<UserAccessGrant> findByUserIdAndProductAndReason(UUID userId, String product, String reason);

    List<UserAccessGrant> findByUserIdAndProductOrderByCreatedAtDesc(UUID userId, String product);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select g from UserAccessGrant g where g.userId = :userId and g.product = :product " +
           "and g.revokedAt is null and g.startsAt <= :now and g.expiresAt > :now " +
           "order by g.expiresAt")
    List<UserAccessGrant> findActiveForUpdate(@Param("userId") UUID userId,
                                              @Param("product") String product,
                                              @Param("now") Instant now);

    @Modifying
    @Query(value = """
            INSERT INTO user_access_grants
                (id, user_id, product, starts_at, expires_at, reason, created_by, created_at, usage_limit, usage_count)
            VALUES
                (:id, :userId, :product, :now, :expiresAt, 'FREE_TRIAL', 'ADMIN_POLICY', :now, :limit, 0)
            ON CONFLICT (user_id, product) WHERE reason = 'FREE_TRIAL' DO NOTHING
            """, nativeQuery = true)
    void ensureFreeTrial(@Param("id") UUID id,
                         @Param("userId") UUID userId,
                         @Param("product") String product,
                         @Param("now") Instant now,
                         @Param("expiresAt") Instant expiresAt,
                         @Param("limit") int limit);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select g from UserAccessGrant g where g.userId = :userId and g.product = :product " +
           "and g.reason = 'FREE_TRIAL'")
    Optional<UserAccessGrant> findFreeTrialForUpdate(@Param("userId") UUID userId,
                                                     @Param("product") String product);
}
