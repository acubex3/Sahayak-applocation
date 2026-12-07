package com.sahayak.auth.domain;

import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.PreUpdate;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "users")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class User {

    @Id
    private UUID id;

    @Enumerated(EnumType.STRING)
    private UserRole role;

    private String name;

    private String mobile;

    private String email;

    private String passwordHash;

    private boolean mobileVerified;

    private String photoUrl;

    private String shopName;

    private String address;

    private Double latitude;

    private Double longitude;

    private String idProofUrl;

    private String categoryId;

    @Enumerated(EnumType.STRING)
    private ApprovalStatus approvalStatus = ApprovalStatus.APPROVED;

    private String rejectionReason;

    private Instant reviewedAt;

    private Instant deletionRequestedAt;

    private Instant createdAt;

    private Instant updatedAt;

    public User(UserRole role, String name, String mobile, String email, String passwordHash) {
        this.id = UUID.randomUUID();
        this.role = role;
        this.name = name;
        this.mobile = mobile;
        this.email = email;
        this.passwordHash = passwordHash;
        this.createdAt = Instant.now();
        this.updatedAt = this.createdAt;
    }

    public void setPartnerDetails(String categoryId, String shopName, String address, double latitude,
                                  double longitude, String idProofUrl) {
        this.categoryId = categoryId;
        this.shopName = shopName;
        this.address = address;
        this.latitude = latitude;
        this.longitude = longitude;
        this.idProofUrl = idProofUrl;
    }

    public void setCustomerLocation(String address, Double latitude, Double longitude) {
        this.address = address;
        this.latitude = latitude;
        this.longitude = longitude;
    }

    public void updateDetails(String name, String email, String shopName, String address,
                              Double latitude, Double longitude) {
        if (name != null) {
            this.name = name;
        }
        if (email != null) {
            this.email = email;
        }
        if (shopName != null) {
            this.shopName = shopName;
        }
        if (address != null) {
            this.address = address;
        }
        if (latitude != null) {
            this.latitude = latitude;
        }
        if (longitude != null) {
            this.longitude = longitude;
        }
    }

    public void awaitApproval() {
        this.approvalStatus = ApprovalStatus.PENDING;
        this.rejectionReason = null;
        this.reviewedAt = null;
    }

    public void approve(Instant reviewedAt) {
        this.approvalStatus = ApprovalStatus.APPROVED;
        this.rejectionReason = null;
        this.reviewedAt = reviewedAt;
    }

    public void reject(String reason, Instant reviewedAt) {
        this.approvalStatus = ApprovalStatus.REJECTED;
        this.rejectionReason = reason;
        this.reviewedAt = reviewedAt;
    }

    public void changeMobile(String newMobile) {
        this.mobile = newMobile;
        this.mobileVerified = true;
    }

    public void markMobileVerified() {
        this.mobileVerified = true;
    }

    public void changePhoto(String photoUrl) {
        this.photoUrl = photoUrl;
    }

    public void requestDeletion(Instant requestedAt) {
        if (this.deletionRequestedAt == null) {
            this.deletionRequestedAt = requestedAt;
        }
    }

    @PreUpdate
    void touch() {
        this.updatedAt = Instant.now();
    }
}
