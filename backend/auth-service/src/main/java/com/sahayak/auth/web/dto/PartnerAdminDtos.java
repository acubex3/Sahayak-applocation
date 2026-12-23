package com.sahayak.auth.web.dto;

import com.sahayak.auth.domain.ApprovalStatus;
import com.sahayak.auth.domain.User;

import java.time.Instant;
import java.util.UUID;

public final class PartnerAdminDtos {

    private PartnerAdminDtos() {
    }

    public record PartnerView(
            UUID id,
            String displayId,
            String name,
            String email,
            String mobile,
            String shopName,
            String address,
            Double latitude,
            Double longitude,
            String idProofUrl,
            String categoryId,
            ApprovalStatus approvalStatus,
            String rejectionReason,
            Instant createdAt,
            Instant reviewedAt,
            boolean hasPhoto) {

        public static PartnerView from(User user) {
            return new PartnerView(
                    user.getId(),
                    user.getDisplayId(),
                    user.getName(),
                    user.getEmail(),
                    user.getMobile(),
                    user.getShopName(),
                    user.getAddress(),
                    user.getLatitude(),
                    user.getLongitude(),
                    user.getIdProofUrl(),
                    user.getCategoryId(),
                    user.getApprovalStatus(),
                    user.getRejectionReason(),
                    user.getCreatedAt(),
                    user.getReviewedAt(),
                    user.getPhotoUrl() != null);
        }
    }

    public record RejectRequest(String reason) {
    }
}
