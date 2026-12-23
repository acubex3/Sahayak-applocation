package com.sahayak.auth.domain;

import jakarta.persistence.Column;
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
import java.time.LocalDate;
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

    @Column(name = "display_id", nullable = false, unique = true, length = 24)
    private String displayId;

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

    private String googleSub;

    private boolean profileComplete = true;

    @Enumerated(EnumType.STRING)
    private ApprovalStatus approvalStatus = ApprovalStatus.APPROVED;

    private String rejectionReason;

    private Instant reviewedAt;

    private Instant deletionRequestedAt;

    private LocalDate dateOfBirth;

    private Instant termsAcceptedAt;

    private String policyVersion;

    private String nomineeName;

    private String nomineeRelation;

    private String nomineeMobile;

    private Instant erasedAt;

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

    /** Creates an account from a verified Google identity. Mobile and password are added during registration. */
    public static User fromGoogle(UserRole role, String name, String email, String googleSub) {
        User user = new User(role, name, null, email, null);
        user.googleSub = googleSub;
        user.profileComplete = false;
        return user;
    }

    public boolean isGoogleLinked() {
        return googleSub != null;
    }

    public void assignDisplayId(String displayId) {
        this.displayId = displayId;
    }

    public void linkGoogle(String googleSub) {
        this.googleSub = googleSub;
    }

    public void setPartnerDetails(String categoryId, String shopName, String address, Double latitude,
                                  Double longitude, String idProofUrl) {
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

    public void changeMobileFromAdmin(String newMobile) {
        this.mobile = newMobile;
        this.mobileVerified = false;
    }

    public void markMobileVerified() {
        this.mobileVerified = true;
    }

    /** Marks onboarding done for a Google-created account after its details and mobile are saved. */
    public void markProfileComplete() {
        this.profileComplete = true;
    }

    public void markProfileIncomplete() {
        this.profileComplete = false;
    }

    public void changePhoto(String photoUrl) {
        this.photoUrl = photoUrl;
    }

    public void changePasswordHash(String newPasswordHash) {
        this.passwordHash = newPasswordHash;
    }

    public void requestDeletion(Instant requestedAt) {
        if (this.deletionRequestedAt == null) {
            this.deletionRequestedAt = requestedAt;
        }
    }

    public void recordConsent(LocalDate dateOfBirth, Instant acceptedAt, String policyVersion) {
        this.dateOfBirth = dateOfBirth;
        this.termsAcceptedAt = acceptedAt;
        this.policyVersion = policyVersion;
    }

    public void setNominee(String name, String relation, String mobile) {
        this.nomineeName = name;
        this.nomineeRelation = relation;
        this.nomineeMobile = mobile;
    }

    public boolean isErased() {
        return erasedAt != null;
    }

    /** Removes personal data but keeps the row so bookings and tax records still reference a valid user. */
    public void erase(Instant now) {
        this.erasedAt = now;
        this.name = "Deleted user";
        this.email = null;
        this.mobile = null;
        this.mobileVerified = false;
        this.passwordHash = null;
        this.googleSub = null;
        this.photoUrl = null;
        this.shopName = null;
        this.address = null;
        this.latitude = null;
        this.longitude = null;
        this.idProofUrl = null;
        this.dateOfBirth = null;
        this.nomineeName = null;
        this.nomineeRelation = null;
        this.nomineeMobile = null;
        this.approvalStatus = ApprovalStatus.REJECTED;
        this.rejectionReason = "Account deleted";
    }

    @PreUpdate
    void touch() {
        this.updatedAt = Instant.now();
    }
}
