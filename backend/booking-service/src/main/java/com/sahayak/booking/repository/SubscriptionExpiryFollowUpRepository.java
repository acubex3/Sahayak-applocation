package com.sahayak.booking.repository;

import com.sahayak.booking.domain.SubscriptionExpiryFollowUp;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public interface SubscriptionExpiryFollowUpRepository
        extends JpaRepository<SubscriptionExpiryFollowUp, UUID> {

    @Query(value = """
            SELECT * FROM subscription_expiry_followups
            WHERE status = 'PENDING' AND next_attempt_at <= :now
            ORDER BY next_attempt_at
            LIMIT :limit
            FOR UPDATE SKIP LOCKED
            """, nativeQuery = true)
    List<SubscriptionExpiryFollowUp> lockDue(@Param("now") Instant now, @Param("limit") int limit);
}
