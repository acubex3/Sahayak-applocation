package com.sahayak.livejobs.repository;

import com.sahayak.livejobs.domain.AssignmentStatus;
import com.sahayak.livejobs.domain.LiveJobAssignment;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface LiveJobAssignmentRepository extends JpaRepository<LiveJobAssignment, UUID> {
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select a from LiveJobAssignment a where a.id = :id")
    java.util.Optional<LiveJobAssignment> findForUpdate(@Param("id") UUID id);

    boolean existsByJobIdAndWorkerId(UUID jobId, UUID workerId);
    Optional<LiveJobAssignment> findByJobIdAndWorkerId(UUID jobId, UUID workerId);
    List<LiveJobAssignment> findByJobIdOrderByAcceptedAtAsc(UUID jobId);
    List<LiveJobAssignment> findByWorkerIdOrderByAcceptedAtDesc(UUID workerId);
    long countByJobId(UUID jobId);
    long countByJobIdAndStatus(UUID jobId, AssignmentStatus status);
    long countByWorkerIdAndStatus(UUID workerId, AssignmentStatus status);
}
