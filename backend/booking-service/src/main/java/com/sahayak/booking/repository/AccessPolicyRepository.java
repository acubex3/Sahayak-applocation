package com.sahayak.booking.repository;

import com.sahayak.booking.domain.AccessPolicy;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AccessPolicyRepository extends JpaRepository<AccessPolicy, String> {
}
