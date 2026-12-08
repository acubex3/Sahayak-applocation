package com.sahayak.auth.repository;

import com.sahayak.auth.domain.PrivacyRequest;
import com.sahayak.auth.domain.PrivacyRequest.Status;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface PrivacyRequestRepository extends JpaRepository<PrivacyRequest, UUID> {

    List<PrivacyRequest> findByUserIdOrderByCreatedAtDesc(UUID userId);

    List<PrivacyRequest> findByStatusOrderByDueAtAsc(Status status);
}
