package com.sahayak.auth.service;

import com.sahayak.auth.config.SahayakProperties;
import com.sahayak.auth.domain.ApprovalStatus;
import com.sahayak.auth.domain.OtpPurpose;
import com.sahayak.auth.domain.PrivacyRequest;
import com.sahayak.auth.domain.User;
import com.sahayak.auth.domain.UserRole;
import com.sahayak.auth.repository.PrivacyRequestRepository;
import com.sahayak.auth.repository.UserRepository;
import com.sahayak.auth.web.dto.AuthDtos.AccountExport;
import com.sahayak.auth.web.dto.AuthDtos.CompleteProfileRequest;
import com.sahayak.auth.web.dto.AuthDtos.DeletionResponse;
import com.sahayak.auth.web.dto.AuthDtos.DocumentResponse;
import com.sahayak.auth.web.dto.AuthDtos.NomineeRequest;
import com.sahayak.auth.web.dto.AuthDtos.OtpSentResponse;
import com.sahayak.auth.web.dto.AuthDtos.PhotoResponse;
import com.sahayak.auth.web.dto.AuthDtos.PrivacyRequestCreate;
import com.sahayak.auth.web.dto.AuthDtos.PrivacyRequestDto;
import com.sahayak.auth.web.dto.AuthDtos.ProfileUpdateRequest;
import com.sahayak.auth.web.dto.UserDto;
import com.sahayak.common.error.ApiException;
import com.sahayak.common.validation.Validation;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class ProfileService {

    private static final Map<String, String> PHOTO_EXTENSIONS = Map.of(
            "image/jpeg", ".jpg",
            "image/png", ".png",
            "image/webp", ".webp");

    private static final Map<String, String> DOCUMENT_EXTENSIONS = Map.of(
            "image/jpeg", ".jpg",
            "image/png", ".png",
            "image/webp", ".webp",
            "application/pdf", ".pdf");
    private static final String PRIVATE_PREFIX = "private:";

    private final UserRepository users;
    private final PrivacyRequestRepository privacyRequests;
    private final OtpService otpService;
    private final SahayakProperties properties;
    private final PasswordEncoder passwordEncoder;

    @Transactional(readOnly = true)
    public UserDto getProfile(UUID userId) {
        return UserDto.from(findUser(userId));
    }

    @Transactional
    public UserDto updateProfile(UUID userId, ProfileUpdateRequest request) {
        User user = findUser(userId);
        String name = request.name() == null ? null : AuthService.requireName(request.name());
        String email = null;
        if (request.email() != null) {
            email = Validation.requireEmail(request.email());
            if (!email.equals(user.getEmail()) && users.existsByEmail(email)) {
                throw ApiException.conflict("An account with this email already exists");
            }
        }
        if (request.latitude() != null || request.longitude() != null) {
            Double latitude = request.latitude() != null ? request.latitude() : user.getLatitude();
            Double longitude = request.longitude() != null ? request.longitude() : user.getLongitude();
            AuthService.validateCoordinates(latitude, longitude);
        }
        user.updateDetails(name, email, trimOrNull(request.shopName()), trimOrNull(request.address()),
                request.latitude(), request.longitude());
        return UserDto.from(user);
    }

    @Transactional
    public PhotoResponse uploadPhoto(UUID userId, MultipartFile file) {
        User user = findUser(userId);
        if (file == null || file.isEmpty()) {
            throw ApiException.badRequest("Please choose a photo to upload");
        }
        String extension = PHOTO_EXTENSIONS.get(file.getContentType());
        if (extension == null) {
            throw ApiException.badRequest("Upload a JPEG, PNG or WebP image");
        }
        String fileName = userId + "-" + UUID.randomUUID() + extension;
        Path directory = Path.of(properties.storage().uploadDir()).toAbsolutePath().normalize();
        try {
            Files.createDirectories(directory);
            Files.copy(file.getInputStream(), directory.resolve(fileName), StandardCopyOption.REPLACE_EXISTING);
        } catch (IOException e) {
            throw new UncheckedIOException("Could not store profile photo", e);
        }
        String photoUrl = "/uploads/" + fileName;
        user.changePhoto(photoUrl);
        return new PhotoResponse(photoUrl);
    }

    /** Photo for the admin portal; unlike the public one it is available before approval. */
    @Transactional(readOnly = true)
    public Resource adminPartnerPhoto(UUID userId) {
        User user = findUser(userId);
        String photo = user.getPhotoUrl();
        if (user.isErased() || photo == null
                || !photo.matches("/uploads/" + userId + "-[0-9a-f-]{36}\\.(jpg|png|webp)")) {
            throw ApiException.notFound("Photo not found");
        }
        Path directory = Path.of(properties.storage().uploadDir()).toAbsolutePath().normalize();
        Path path = directory.resolve(photo.substring("/uploads/".length())).normalize();
        if (!path.startsWith(directory) || !Files.isRegularFile(path)) {
            throw ApiException.notFound("Photo not found");
        }
        return new FileSystemResource(path);
    }

    @Transactional(readOnly = true)
    public Resource adminPartnerIdProof(UUID userId) {
        User user = findUser(userId);
        String reference = user.getIdProofUrl();
        if (user.getRole() != UserRole.SAHAYAK || user.isErased()
                || reference == null || !reference.startsWith(PRIVATE_PREFIX)) {
            throw ApiException.notFound("ID proof not found");
        }
        String fileName = reference.substring(PRIVATE_PREFIX.length());
        if (!fileName.matches(java.util.regex.Pattern.quote(userId.toString())
                + "-[0-9a-f-]{36}\\.(jpg|png|webp|pdf)")) {
            throw ApiException.notFound("ID proof not found");
        }
        Path directory = privateDocumentDirectory();
        Path path = directory.resolve(fileName).normalize();
        if (!path.startsWith(directory) || !Files.isRegularFile(path)) {
            throw ApiException.notFound("ID proof not found");
        }
        return new FileSystemResource(path);
    }

    @Transactional(readOnly = true)
    public Resource publicPartnerPhoto(UUID userId) {
        User user = findUser(userId);
        String photo = user.getPhotoUrl();
        if (user.getRole() != UserRole.SAHAYAK || user.isErased()
                || user.getApprovalStatus() != ApprovalStatus.APPROVED || photo == null
                || !photo.matches("/uploads/" + userId + "-[0-9a-f-]{36}\\.(jpg|png|webp)")) {
            throw ApiException.notFound("Photo not found");
        }
        Path directory = Path.of(properties.storage().uploadDir()).toAbsolutePath().normalize();
        Path path = directory.resolve(photo.substring("/uploads/".length())).normalize();
        if (!path.startsWith(directory) || !Files.isRegularFile(path)) {
            throw ApiException.notFound("Photo not found");
        }
        return new FileSystemResource(path);
    }

    @Transactional
    public void removePhoto(UUID userId) {
        User user = findUser(userId);
        String photo = user.getPhotoUrl();
        if (photo != null && photo.matches("/uploads/" + userId + "-[0-9a-f-]{36}\\.(jpg|png|webp)")) {
            Path directory = Path.of(properties.storage().uploadDir()).toAbsolutePath().normalize();
            try {
                Files.deleteIfExists(directory.resolve(photo.substring("/uploads/".length())).normalize());
            } catch (IOException e) {
                throw new UncheckedIOException("Could not remove profile photo", e);
            }
        }
        user.changePhoto(null);
    }

    @Transactional
    public OtpSentResponse requestMobileChangeOtp(UUID userId, String rawMobile) {
        User user = findUser(userId);
        String mobile = Validation.requireIndianMobile(rawMobile);
        if (mobile.equals(user.getMobile())) {
            throw ApiException.badRequest("This is already your mobile number");
        }
        ensureMobileFree(mobile, userId);
        otpService.send(mobile, OtpPurpose.MOBILE_CHANGE);
        return new OtpSentResponse(properties.otp().ttl().toSeconds());
    }

    @Transactional
    public UserDto verifyMobileChange(UUID userId, String rawMobile, String code) {
        User user = findUser(userId);
        String mobile = Validation.requireIndianMobile(rawMobile);
        ensureMobileFree(mobile, userId);
        otpService.verify(mobile, OtpPurpose.MOBILE_CHANGE, code);
        user.changeMobile(mobile);
        return UserDto.from(user);
    }

    @Transactional
    public DeletionResponse requestAccountDeletion(UUID userId) {
        User user = findUser(userId);
        Instant requestedAt = Instant.now();
        user.requestDeletion(requestedAt);
        return new DeletionResponse(user.getDeletionRequestedAt().plus(properties.account().deletionGracePeriod()));
    }

    @Transactional
    public void changePassword(UUID userId, String currentPassword, String newPassword) {
        User user = findUser(userId);
        if (!passwordEncoder.matches(currentPassword, user.getPasswordHash())) {
            throw ApiException.badRequest("Current password is incorrect");
        }
        Validation.requirePassword(newPassword);
        if (passwordEncoder.matches(newPassword, user.getPasswordHash())) {
            throw ApiException.badRequest("New password must be different from the current password");
        }
        user.changePasswordHash(passwordEncoder.encode(newPassword));
    }

    /**
     * Validates every field before consuming the OTP, so a rejected request never burns a valid code.
     * noRollbackFor keeps the failed-attempt count when the OTP is wrong.
     */
    @Transactional(noRollbackFor = ApiException.class)
    public UserDto completeProfile(UUID userId, CompleteProfileRequest request) {
        User user = findUser(userId);
        if (user.isProfileComplete()) {
            throw ApiException.badRequest("Your profile is already complete");
        }
        String mobile = Validation.requireIndianMobile(request.mobile());
        ensureMobileFree(mobile, userId);
        LocalDate dateOfBirth = PrivacyRules.requireAdult(request.dateOfBirth());
        if (!request.termsAccepted()) {
            throw ApiException.badRequest("Please accept the terms and privacy policy to continue");
        }

        boolean partner = user.getRole() == UserRole.SAHAYAK;
        if (partner) {
            if (request.categoryId() == null || request.categoryId().isBlank()) {
                throw ApiException.badRequest("Please choose the service category you offer");
            }
            AuthService.validateCoordinates(request.latitude(), request.longitude());
            requireOwnedDocument(userId, request.idProofUrl());
        } else if (request.latitude() != null || request.longitude() != null) {
            AuthService.validateCoordinates(request.latitude(), request.longitude());
        }

        otpService.verify(mobile, OtpPurpose.MOBILE_CHANGE, request.code());

        if (partner) {
            user.setPartnerDetails(request.categoryId().trim(), trimOrNull(request.shopName()),
                    trimOrNull(request.address()), request.latitude(), request.longitude(),
                    request.idProofUrl().trim());
        } else if (request.latitude() != null || trimOrNull(request.address()) != null) {
            user.setCustomerLocation(trimOrNull(request.address()), request.latitude(), request.longitude());
        }

        user.changeMobile(mobile);
        user.recordConsent(dateOfBirth, Instant.now(), PrivacyRules.POLICY_VERSION);
        user.markProfileComplete();
        return UserDto.from(user);
    }

    @Transactional
    public DocumentResponse uploadDocument(UUID userId, MultipartFile file) {
        findUser(userId);
        if (file == null || file.isEmpty()) {
            throw ApiException.badRequest("Please choose a document to upload");
        }
        String extension = DOCUMENT_EXTENSIONS.get(file.getContentType());
        if (extension == null) {
            throw ApiException.badRequest("Upload a JPEG, PNG, WebP or PDF file");
        }
        String fileName = userId + "-" + UUID.randomUUID() + extension;
        Path directory = privateDocumentDirectory();
        try {
            Files.createDirectories(directory);
            Files.copy(file.getInputStream(), directory.resolve(fileName), StandardCopyOption.REPLACE_EXISTING);
        } catch (IOException e) {
            throw new UncheckedIOException("Could not store document", e);
        }
        return new DocumentResponse(PRIVATE_PREFIX + fileName);
    }

    /** Only accepts a document reference that this user uploaded; the file itself is never publicly served. */
    private String requireOwnedDocument(UUID userId, String reference) {
        if (reference == null || reference.isBlank()) {
            throw ApiException.badRequest("Please upload your ID proof document");
        }
        String fileName = reference.trim().startsWith(PRIVATE_PREFIX)
                ? reference.trim().substring(PRIVATE_PREFIX.length()) : null;
        if (fileName == null || fileName.contains("/") || fileName.contains("\\")
                || !fileName.startsWith(userId + "-")
                || !Files.exists(privateDocumentDirectory().resolve(fileName))) {
            throw ApiException.badRequest("ID proof document is invalid. Please upload it again.");
        }
        return reference.trim();
    }

    private Path privateDocumentDirectory() {
        return Path.of(properties.storage().uploadDir()).toAbsolutePath().normalize()
                .resolveSibling("private-documents");
    }

    @Transactional
    public void changeNominee(UUID userId, NomineeRequest request) {
        User user = findUser(userId);
        String name = trimOrNull(request.name());
        if (name == null) {
            user.setNominee(null, null, null);
            return;
        }
        String mobile = trimOrNull(request.mobile());
        if (mobile != null) {
            mobile = Validation.requireIndianMobile(mobile);
        }
        user.setNominee(name, trimOrNull(request.relation()), mobile);
    }

    @Transactional(readOnly = true)
    public AccountExport exportAccount(UUID userId) {
        User user = findUser(userId);
        List<PrivacyRequestDto> requests = privacyRequests.findByUserIdOrderByCreatedAtDesc(userId).stream()
                .map(ProfileService::toDto)
                .toList();
        return new AccountExport(
                UserDto.from(user),
                user.getPolicyVersion(),
                user.getTermsAcceptedAt(),
                requests,
                "Your profile, consent and request history are listed here. Your bookings and notifications "
                        + "are available in the app's booking history and notifications screens.");
    }

    @Transactional
    public PrivacyRequestDto createPrivacyRequest(UUID userId, PrivacyRequestCreate request) {
        findUser(userId);
        PrivacyRequest.Type type;
        try {
            type = PrivacyRequest.Type.valueOf(request.type().trim().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException e) {
            throw ApiException.badRequest("Please choose a valid request type");
        }
        Instant now = Instant.now();
        Instant dueAt = now.plus(Duration.ofDays(PrivacyRules.GRIEVANCE_RESPONSE_DAYS));
        PrivacyRequest saved = privacyRequests.save(
                new PrivacyRequest(userId, type, request.message().trim(), now, dueAt));
        return toDto(saved);
    }

    @Transactional(readOnly = true)
    public List<PrivacyRequestDto> listPrivacyRequests(UUID userId) {
        return privacyRequests.findByUserIdOrderByCreatedAtDesc(userId).stream()
                .map(ProfileService::toDto)
                .toList();
    }

    private static PrivacyRequestDto toDto(PrivacyRequest request) {
        return new PrivacyRequestDto(request.getId(), request.getType().name(), request.getMessage(),
                request.getStatus().name(), request.getDueAt(), request.getCreatedAt(), request.getResolvedAt());
    }

    private User findUser(UUID userId) {
        return users.findById(userId).orElseThrow(() -> ApiException.notFound("Account not found"));
    }

    private void ensureMobileFree(String mobile, UUID userId) {
        if (users.existsByMobileAndIdNot(mobile, userId)) {
            throw ApiException.conflict("This mobile number is already linked to another account");
        }
    }

    private static String trimOrNull(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
