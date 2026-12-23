package com.sahayak.livejobs.repository;

import com.sahayak.livejobs.domain.JobCategory;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface JobCategoryRepository extends JpaRepository<JobCategory, String> {
    List<JobCategory> findByActiveTrueOrderBySortOrderAsc();
    Optional<JobCategory> findByIdAndActiveTrue(String id);
    List<JobCategory> findAllByOrderBySortOrderAsc();
}
