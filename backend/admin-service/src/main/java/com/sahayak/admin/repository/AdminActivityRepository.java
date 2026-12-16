package com.sahayak.admin.repository;

import com.sahayak.admin.domain.AdminActivity;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public interface AdminActivityRepository extends JpaRepository<AdminActivity, UUID> {

    Page<AdminActivity> findAll(Pageable pageable);

    long countByCreatedAtGreaterThanEqual(Instant since);

    List<AdminActivity> findByActionAndTargetTypeAndTargetIdOrderByCreatedAtDesc(
            String action, String targetType, String targetId);
}
