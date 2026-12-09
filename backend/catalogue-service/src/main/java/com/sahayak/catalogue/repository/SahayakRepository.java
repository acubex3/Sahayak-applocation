package com.sahayak.catalogue.repository;

import com.sahayak.catalogue.domain.Sahayak;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import jakarta.persistence.LockModeType;
import java.util.Optional;

public interface SahayakRepository extends JpaRepository<Sahayak, String>, JpaSpecificationExecutor<Sahayak> {
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select s from Sahayak s where s.id = :id")
    Optional<Sahayak> findForRateUpdate(@Param("id") String id);
}
