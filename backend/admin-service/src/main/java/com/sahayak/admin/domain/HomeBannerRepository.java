package com.sahayak.admin.domain;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface HomeBannerRepository extends JpaRepository<HomeBanner, UUID> {
    List<HomeBanner> findAllByOrderByOrderIndexAscCreatedAtAsc();

    List<HomeBanner> findAllByStatusOrderByOrderIndexAscCreatedAtAsc(String status);

    long countByStatusNot(String status);
}
