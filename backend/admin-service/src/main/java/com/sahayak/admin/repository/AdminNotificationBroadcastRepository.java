package com.sahayak.admin.repository;

import com.sahayak.admin.domain.AdminNotificationBroadcast;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface AdminNotificationBroadcastRepository extends JpaRepository<AdminNotificationBroadcast, UUID> {

    List<AdminNotificationBroadcast> findTop100ByOrderByCreatedAtDesc();
}
