package com.sahayak.livejobs.repository;

import com.sahayak.livejobs.domain.LiveJobReport;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface LiveJobReportRepository extends JpaRepository<LiveJobReport, UUID> {
}
