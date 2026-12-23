package com.sahayak.livejobs.repository;

import com.sahayak.livejobs.domain.LiveJob;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface LiveJobRepository extends JpaRepository<LiveJob, UUID> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select j from LiveJob j where j.id = :id")
    Optional<LiveJob> findForUpdate(@Param("id") UUID id);

    List<LiveJob> findByClientIdOrderByCreatedAtDesc(UUID clientId);

    long countByClientId(UUID clientId);

    @Query(value = """
            select nextval('live_job_reference_seq')
            """, nativeQuery = true)
    long nextReferenceNumber();

    @Query(value = """
            select * from live_jobs j
            where j.status in ('OPEN', 'PARTIALLY_FILLED')
              and j.accepted_count < j.total_vacancies
              and (j.expires_at is null or j.expires_at > :now)
              and j.start_date >= :today
              and (:search is null
                   or lower(j.title) like concat('%', lower(:search), '%')
                   or lower(j.category_name) like concat('%', lower(:search), '%')
                   or lower(j.description) like concat('%', lower(:search), '%'))
              and (:durationFilter is null
                   or (:durationFilter = 'ONE_DAY' and j.duration_days = 1)
                   or (:durationFilter = 'MULTIPLE_DAYS' and j.duration_days > 1))
              and (:lat is null or :lng is null
                   or j.latitude is null or j.longitude is null
                   or 6371 * 2 * asin(sqrt(least(1,
                      power(sin(radians(j.latitude - :lat) / 2), 2)
                      + cos(radians(:lat)) * cos(radians(j.latitude))
                      * power(sin(radians(j.longitude - :lng) / 2), 2)
                   ))) <= :radiusKm)
            order by j.created_at desc
            limit :resultLimit
            """, nativeQuery = true)
    List<LiveJob> discover(@Param("today") LocalDate today, @Param("now") Instant now,
                           @Param("search") String search,
                           @Param("durationFilter") String durationFilter,
                           @Param("lat") Double lat, @Param("lng") Double lng,
                           @Param("radiusKm") int radiusKm, @Param("resultLimit") int resultLimit);
}
