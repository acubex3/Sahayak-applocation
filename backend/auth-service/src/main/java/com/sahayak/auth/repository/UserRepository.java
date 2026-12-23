package com.sahayak.auth.repository;

import com.sahayak.auth.domain.ApprovalStatus;
import com.sahayak.auth.domain.User;
import com.sahayak.auth.domain.UserRole;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface UserRepository extends JpaRepository<User, UUID> {

    Optional<User> findByEmail(String email);

    Optional<User> findByGoogleSub(String googleSub);

    Optional<User> findByMobile(String mobile);

    boolean existsByEmail(String email);

    boolean existsByMobile(String mobile);

    List<User> findByRoleAndApprovalStatusOrderByCreatedAtAsc(UserRole role, ApprovalStatus approvalStatus);

    List<User> findByRoleAndErasedAtIsNullOrderByCreatedAtDesc(UserRole role);

    boolean existsByMobileAndIdNot(String mobile, UUID id);

    boolean existsByEmailAndIdNot(String email, UUID id);

    long countByRole(UserRole role);

    @Query(value = "SELECT nextval('customer_display_id_seq')", nativeQuery = true)
    long nextCustomerDisplayId();

    @Query(value = "SELECT nextval('sahayak_display_id_seq')", nativeQuery = true)
    long nextSahayakDisplayId();

    List<User> findByDeletionRequestedAtBeforeAndErasedAtIsNull(Instant cutoff);

    @Query("select u.id from User u where u.role = :role")
    List<UUID> findIdsByRole(@Param("role") UserRole role);

    @Query("select u.id from User u where u.role = :role and u.erasedAt is null "
            + "and u.deletionRequestedAt is null")
    List<UUID> findActiveIdsByRole(@Param("role") UserRole role);
}
