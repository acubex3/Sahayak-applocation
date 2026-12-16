package com.sahayak.booking.repository;

import com.sahayak.booking.domain.PaymentOrder;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface PaymentOrderRepository extends JpaRepository<PaymentOrder, UUID> {
    Optional<PaymentOrder> findByUserIdAndIdempotencyKey(UUID userId, String idempotencyKey);
    Optional<PaymentOrder> findByIdAndUserId(UUID id, UUID userId);
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select o from PaymentOrder o where o.id = :id and o.userId = :userId")
    Optional<PaymentOrder> findForUpdate(@Param("id") UUID id, @Param("userId") UUID userId);
    List<PaymentOrder> findByUserIdOrderByCreatedAtDesc(UUID userId);
    List<PaymentOrder> findByUserIdAndPurposeAndStatus(UUID userId, PaymentOrder.Purpose purpose,
                                                       PaymentOrder.Status status);
    List<PaymentOrder> findByUserIdAndPurposeAndStatusAndReferenceId(UUID userId, PaymentOrder.Purpose purpose,
                                                                     PaymentOrder.Status status, String referenceId);
}
