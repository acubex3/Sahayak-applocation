package com.sahayak.catalogue.repository;

import com.sahayak.catalogue.domain.Sahayak;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;

public interface SahayakRepository extends JpaRepository<Sahayak, String>, JpaSpecificationExecutor<Sahayak> {
}
