package com.sahayak.auth.service;

import com.sahayak.auth.domain.ApprovalStatus;
import com.sahayak.auth.domain.User;
import com.sahayak.auth.domain.UserRole;
import com.sahayak.auth.repository.UserRepository;
import com.sahayak.common.error.ApiException;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class PartnerApprovalService {

    private static final int MAX_REASON_LENGTH = 500;

    private final UserRepository users;

    @Transactional(readOnly = true)
    public List<User> listByStatus(ApprovalStatus status) {
        return users.findByRoleAndApprovalStatusOrderByCreatedAtAsc(UserRole.SAHAYAK, status).stream()
                .filter(user -> !user.isErased())
                .toList();
    }

    @Transactional(readOnly = true)
    public User get(UUID partnerId) {
        return requirePartner(partnerId);
    }

    @Transactional
    public User approve(UUID partnerId) {
        User partner = requirePartner(partnerId);
        partner.approve(Instant.now());
        return partner;
    }

    @Transactional
    public User reject(UUID partnerId, String reason) {
        if (reason == null || reason.isBlank()) {
            throw ApiException.badRequest("A reason is required to reject a partner");
        }
        String trimmed = reason.trim();
        if (trimmed.length() > MAX_REASON_LENGTH) {
            throw ApiException.badRequest("Reason must be at most " + MAX_REASON_LENGTH + " characters");
        }
        User partner = requirePartner(partnerId);
        partner.reject(trimmed, Instant.now());
        return partner;
    }

    private User requirePartner(UUID partnerId) {
        return users.findById(partnerId)
                .filter(user -> user.getRole() == UserRole.SAHAYAK && !user.isErased())
                .orElseThrow(() -> ApiException.notFound("Partner not found"));
    }
}
