package com.sahayak.auth.service;

import com.sahayak.auth.config.SahayakProperties;
import com.sahayak.auth.domain.OtpPurpose;
import com.sahayak.auth.domain.User;
import com.sahayak.auth.repository.UserRepository;
import com.sahayak.auth.web.dto.AuthDtos.DeletionResponse;
import com.sahayak.auth.web.dto.AuthDtos.OtpSentResponse;
import com.sahayak.auth.web.dto.AuthDtos.PhotoResponse;
import com.sahayak.auth.web.dto.AuthDtos.ProfileUpdateRequest;
import com.sahayak.auth.web.dto.UserDto;
import com.sahayak.common.error.ApiException;
import com.sahayak.common.validation.Validation;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class ProfileService {

    private static final Map<String, String> PHOTO_EXTENSIONS = Map.of(
            "image/jpeg", ".jpg",
            "image/png", ".png",
            "image/webp", ".webp");

    private final UserRepository users;
    private final OtpService otpService;
    private final SahayakProperties properties;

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
