package com.sahayak.livejobs.repository;

import com.sahayak.livejobs.domain.LiveJobNotification;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface LiveJobNotificationRepository extends JpaRepository<LiveJobNotification, UUID> {
    List<LiveJobNotification> findTop100ByUserIdOrderByCreatedAtDesc(UUID userId);

    Optional<LiveJobNotification> findByIdAndUserId(UUID id, UUID userId);

    @Modifying
    @Query("update LiveJobNotification n set n.read = true where n.userId = :userId and n.read = false")
    int markAllRead(@Param("userId") UUID userId);

    @Modifying
    @Query("delete from LiveJobNotification n where n.userId = :userId")
    int deleteByUserId(@Param("userId") UUID userId);
}
