package com.sahayak.auth.web.dto;

import com.sahayak.auth.domain.ApprovalStatus;
import com.sahayak.auth.domain.User;
import com.sahayak.auth.domain.UserRole;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

public record UserDto(
        UUID id,
        String displayId,
        UserRole role,
        String name,
        String mobile,
        String email,
        boolean mobileVerified,
        String photoUrl,
        String shopName,
        String address,
        Double latitude,
        Double longitude,
        String idProofUrl,
        Instant deletionRequestedAt,
        boolean profileComplete,
        boolean googleLinked,
        ApprovalStatus approvalStatus,
        LocalDate dateOfBirth,
        String nomineeName,
        String nomineeRelation,
        String nomineeMobile) {

    public static UserDto from(User user) {
        return new UserDto(
                user.getId(),
                user.getDisplayId(),
                user.getRole(),
                user.getName(),
                user.getMobile(),
                user.getEmail(),
                user.isMobileVerified(),
                user.getPhotoUrl(),
                user.getShopName(),
                user.getAddress(),
                user.getLatitude(),
                user.getLongitude(),
                user.getIdProofUrl(),
                user.getDeletionRequestedAt(),
                user.isProfileComplete(),
                user.isGoogleLinked(),
                user.getApprovalStatus(),
                user.getDateOfBirth(),
                user.getNomineeName(),
                user.getNomineeRelation(),
                user.getNomineeMobile());
    }
}
