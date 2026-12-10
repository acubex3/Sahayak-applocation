package com.sahayak.catalogue.repository;

import com.sahayak.catalogue.domain.SahayakReview;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.math.BigDecimal;
import java.util.Optional;

public interface SahayakReviewRepository extends JpaRepository<SahayakReview, Long> {

    Optional<SahayakReview> findByBookingId(String bookingId);

    long countBySahayakId(String sahayakId);

    @Query("select avg(r.rating) from SahayakReview r where r.sahayak.id = :sahayakId")
    BigDecimal averageRating(@Param("sahayakId") String sahayakId);
}
