package com.sahayak.booking.repository;

import com.sahayak.booking.domain.PaymentOrder;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface PaymentOrderRepository extends JpaRepository<PaymentOrder, UUID> {
    Page<PaymentOrder> findAllByOrderByCreatedAtDesc(Pageable pageable);
    Optional<PaymentOrder> findByUserIdAndIdempotencyKey(UUID userId, String idempotencyKey);
    Optional<PaymentOrder> findByIdAndUserId(UUID id, UUID userId);
    Optional<PaymentOrder> findByGatewayOrderId(String gatewayOrderId);
    Optional<PaymentOrder> findByGatewayRefundId(String gatewayRefundId);
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select o from PaymentOrder o where o.id = :id and o.userId = :userId")
    Optional<PaymentOrder> findForUpdate(@Param("id") UUID id, @Param("userId") UUID userId);
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select o from PaymentOrder o where o.gatewayOrderId = :gatewayOrderId")
    Optional<PaymentOrder> findByGatewayOrderIdForUpdate(@Param("gatewayOrderId") String gatewayOrderId);
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select o from PaymentOrder o where o.gatewayRefundId = :gatewayRefundId")
    Optional<PaymentOrder> findByGatewayRefundIdForUpdate(@Param("gatewayRefundId") String gatewayRefundId);
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select o from PaymentOrder o where o.purpose = :purpose and o.referenceId = :referenceId " +
           "order by o.createdAt desc")
    List<PaymentOrder> findByPurposeAndReferenceIdForUpdate(
            @Param("purpose") PaymentOrder.Purpose purpose,
            @Param("referenceId") String referenceId);
    List<PaymentOrder> findByUserIdOrderByCreatedAtDesc(UUID userId);
    List<PaymentOrder> findByUserIdAndPurposeAndStatus(UUID userId, PaymentOrder.Purpose purpose,
                                                       PaymentOrder.Status status);
    List<PaymentOrder> findByUserIdAndPurposeAndStatusAndReferenceId(UUID userId, PaymentOrder.Purpose purpose,
                                                                     PaymentOrder.Status status, String referenceId);
    List<PaymentOrder> findByUserIdAndPurposeAndStatusAndAppliedAtIsNullOrderByCreatedAtAsc(
            UUID userId, PaymentOrder.Purpose purpose, PaymentOrder.Status status);
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select o from PaymentOrder o where o.userId = :userId and o.purpose = :purpose " +
           "and o.status = :status and o.appliedAt is null and o.amountInr = :amountInr order by o.createdAt asc")
    List<PaymentOrder> findUnusedPlatformFeeCreditsForUpdate(
            @Param("userId") UUID userId,
            @Param("purpose") PaymentOrder.Purpose purpose,
            @Param("status") PaymentOrder.Status status,
            @Param("amountInr") int amountInr);
}
