package com.sahayak.admin.repository;

import com.sahayak.admin.domain.AdminUser;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface AdminUserRepository extends JpaRepository<AdminUser, UUID> {

    Optional<AdminUser> findByEmail(String email);

    boolean existsByEmail(String email);

    List<AdminUser> findAllByOrderByCreatedAtAsc();

    long countByWorkspaceAndStatus(String workspace, String status);
}
