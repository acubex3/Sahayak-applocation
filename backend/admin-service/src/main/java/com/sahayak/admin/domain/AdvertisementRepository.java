package com.sahayak.admin.domain;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public interface AdvertisementRepository extends JpaRepository<Advertisement, UUID> {
    List<Advertisement> findAllByOrderByPriorityDescDisplayOrderAscCreatedAtAsc();

    @Modifying
    @Query("""
            update Advertisement a
            set a.impressions = a.impressions + 1
            where a.id = :id and a.enabled = true
              and (a.startsAt is null or a.startsAt <= :now)
              and (a.endsAt is null or a.endsAt > :now)
            """)
    int recordImpression(@Param("id") UUID id, @Param("now") Instant now);

    @Modifying
    @Query("""
            update Advertisement a
            set a.clicks = a.clicks + 1
            where a.id = :id and a.enabled = true
              and (a.startsAt is null or a.startsAt <= :now)
              and (a.endsAt is null or a.endsAt > :now)
            """)
    int recordClick(@Param("id") UUID id, @Param("now") Instant now);
}
