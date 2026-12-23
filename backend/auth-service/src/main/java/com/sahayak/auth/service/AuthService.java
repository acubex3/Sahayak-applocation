package com.sahayak.auth.service;

import com.sahayak.auth.config.SahayakProperties;
import com.sahayak.auth.domain.OtpPurpose;
import com.sahayak.auth.domain.User;
import com.sahayak.auth.domain.UserRole;
import com.sahayak.auth.repository.UserRepository;
import com.sahayak.auth.security.FirebasePhoneVerifier;
import com.sahayak.auth.security.GoogleTokenVerifier;
import com.sahayak.auth.security.GoogleTokenVerifier.GoogleIdentity;
import com.sahayak.auth.security.JwtService;
import com.sahayak.auth.web.dto.AuthDtos.AuthResponse;
import com.sahayak.auth.web.dto.AuthDtos.GoogleSignInRequest;
import com.sahayak.auth.web.dto.AuthDtos.LoginRequest;
import com.sahayak.auth.web.dto.AuthDtos.OtpSentResponse;
import com.sahayak.auth.web.dto.AuthDtos.RegisterCustomerRequest;
import com.sahayak.auth.web.dto.AuthDtos.RegisterSahayakRequest;
import com.sahayak.auth.web.dto.UserDto;
import com.sahayak.common.error.ApiException;
import com.sahayak.common.validation.Validation;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.time.LocalDate;
import java.util.HexFormat;
import java.util.Optional;
import java.util.UUID;
@Service
@RequiredArgsConstructor
public class AuthService {

    private static final int MAX_NAME_LENGTH = 120;

    private final UserRepository users;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final OtpService otpService;
    private final SahayakProperties properties;
    private final GoogleTokenVerifier googleTokenVerifier;
    private final FirebasePhoneVerifier firebasePhoneVerifier;

    @Transactional
    public AuthResponse registerCustomer(RegisterCustomerRequest request) {
        String name = requireName(request.name());
        String mobile = Validation.requireIndianMobile(request.mobile());
        String email = Validation.requireEmail(request.email());
        Validation.requirePassword(request.password());
        LocalDate dateOfBirth = PrivacyRules.requireAdult(request.dateOfBirth());
        requireTerms(request.termsAccepted());
        boolean hasLocation = request.latitude() != null || request.longitude() != null;
        if (hasLocation) {
            validateCoordinates(request.latitude(), request.longitude());
        }
        ensureAvailable(mobile, email);
        requireVerifiedMobile(request.phoneToken(), mobile);

        User user = new User(UserRole.CUSTOMER, name, mobile, email, passwordEncoder.encode(request.password()));
        assignDisplayId(user);
        user.markMobileVerified();
        user.recordConsent(dateOfBirth, Instant.now(), PrivacyRules.POLICY_VERSION);
        if (hasLocation) {
            user.setCustomerLocation(trimOrNull(request.address()), request.latitude(), request.longitude());
        }
        users.save(user);
        return issueTokens(user);
    }

    @Transactional
    public AuthResponse registerSahayak(RegisterSahayakRequest request) {
        String name = requireName(request.name());
        String mobile = Validation.requireIndianMobile(request.mobile());
        String email = Validation.requireEmail(request.email());
        Validation.requirePassword(request.password());
        LocalDate dateOfBirth = PrivacyRules.requireAdult(request.dateOfBirth());
        validateCoordinates(request.latitude(), request.longitude());
        requireTerms(request.termsAccepted());
        ensureAvailable(mobile, email);
        requireVerifiedMobile(request.phoneToken(), mobile);

        User user = new User(UserRole.SAHAYAK, name, mobile, email, passwordEncoder.encode(request.password()));
        assignDisplayId(user);
        user.markMobileVerified();
        user.recordConsent(dateOfBirth, Instant.now(), PrivacyRules.POLICY_VERSION);
        user.setPartnerDetails(request.categoryId().trim(), trimOrNull(request.shopName()),
                trimOrNull(request.address()), request.latitude(), request.longitude(), request.idProofUrl());
        user.awaitApproval();
        users.save(user);
        return issueTokens(user);
    }

    /** Pre-check so the app does not send an SMS to a number that already has an account. */
    @Transactional(readOnly = true)
    public void requireMobileAvailable(String rawMobile) {
        if (users.existsByMobile(Validation.requireIndianMobile(rawMobile))) {
            throw ApiException.conflict("An account with this mobile number already exists");
        }
    }

    /** The phone token proves the user received the SMS code for the account's registered mobile. */
    @Transactional
    public void resetPassword(String phoneToken, String newPassword) {
        String mobile = firebasePhoneVerifier.verifiedMobile(phoneToken);
        User user = users.findByMobile(mobile)
                .filter(candidate -> !candidate.isErased())
                .orElseThrow(() -> ApiException.notFound("No account is registered with this mobile number"));
        requireResetPassword(newPassword);
        user.changePasswordHash(passwordEncoder.encode(newPassword));
    }

    @Transactional
    public void updateCredentialsFromAdmin(UUID userId, UserRole role, String rawMobile, String rawPassword) {
        User user = users.findById(userId)
                .filter(account -> !account.isErased() && account.getRole() == role)
                .orElseThrow(() -> ApiException.notFound("Account not found"));

        String mobile = rawMobile == null || rawMobile.isBlank()
                ? null
                : Validation.requireIndianMobile(rawMobile);
        String password = rawPassword == null || rawPassword.isBlank() ? null : rawPassword;
        if (mobile == null && password == null) {
            throw ApiException.badRequest("Enter a new mobile number or password");
        }
        if (mobile != null && !mobile.equals(user.getMobile())
                && users.existsByMobileAndIdNot(mobile, userId)) {
            throw ApiException.conflict("This mobile number is already linked to another account");
        }
        if (password != null) {
            Validation.requirePassword(password);
            requireResetPassword(password);
        }

        if (mobile != null && !mobile.equals(user.getMobile())) {
            user.changeMobileFromAdmin(mobile);
        }
        if (password != null) {
            user.changePasswordHash(passwordEncoder.encode(password));
        }
    }

    @Transactional
    public User createAccountFromAdmin(UserRole role, String rawName, String rawMobile, String rawEmail,
                                       String rawPassword, String categoryId, String shopName, String address) {
        if (role != UserRole.CUSTOMER && role != UserRole.SAHAYAK) {
            throw ApiException.badRequest("Only customer and Sahayak accounts can be created here");
        }
        String name = requireName(rawName);
        String mobile = Validation.requireIndianMobile(rawMobile);
        String email = Validation.requireEmail(rawEmail);
        Validation.requirePassword(rawPassword);
        ensureAvailable(mobile, email);
        User user = new User(role, name, mobile, email, passwordEncoder.encode(rawPassword));
        assignDisplayId(user);
        user.markProfileIncomplete();
        if (role == UserRole.CUSTOMER) {
            user.setCustomerLocation(trimOrNull(address), null, null);
        } else {
            if (categoryId == null || categoryId.isBlank() || categoryId.trim().length() > 64) {
                throw ApiException.badRequest("Choose a Sahayak category");
            }
            user.setPartnerDetails(categoryId.trim(), trimOrNull(shopName), trimOrNull(address),
                    null, null, null);
            user.awaitApproval();
        }
        return users.save(user);
    }

    @Transactional
    public User updateProfileFromAdmin(UUID userId, UserRole role, String rawName, String rawEmail,
                                       String shopName, String address) {
        User user = users.findById(userId)
                .filter(account -> !account.isErased() && account.getRole() == role)
                .orElseThrow(() -> ApiException.notFound("Account not found"));
        String name = rawName == null ? null : requireName(rawName);
        String email = rawEmail == null || rawEmail.isBlank() ? null : Validation.requireEmail(rawEmail);
        if (email != null && !email.equalsIgnoreCase(user.getEmail())
                && users.existsByEmailAndIdNot(email, userId)) {
            throw ApiException.conflict("This email is already linked to another account");
        }
        user.updateDetails(name, email, trimOrNull(shopName), trimOrNull(address), null, null);
        return user;
    }

    private void requireVerifiedMobile(String phoneToken, String mobile) {
        if (!mobile.equals(firebasePhoneVerifier.verifiedMobile(phoneToken))) {
            throw ApiException.badRequest("The verified number does not match the mobile number entered");
        }
    }

    private static void requireResetPassword(String password) {
        if (password == null || password.length() < 6) {
            throw ApiException.badRequest("Password must be at least 6 characters long");
        }
        if (password.getBytes(StandardCharsets.UTF_8).length > 72) {
            throw ApiException.badRequest("Password is too long");
        }
        if (password.chars().distinct().count() == 1) {
            throw ApiException.badRequest("Choose a less predictable password");
        }
    }

    private static void requireTerms(boolean termsAccepted) {
        if (!termsAccepted) {
            throw ApiException.badRequest("Please accept the terms and privacy policy to continue");
        }
    }

    @Transactional(readOnly = true)
    public AuthResponse login(LoginRequest request) {
        String identifier = request.email().trim();
        Optional<User> account;
        if (identifier.contains("@")) {
            account = users.findByEmail(Validation.requireEmail(identifier));
        } else {
            Optional<String> mobile = Validation.normalizeIndianMobile(identifier);
            if (mobile.isEmpty()) {
                throw ApiException.badRequest("Enter a valid email address or mobile number");
            }
            account = users.findByMobile(mobile.get());
        }
        User user = account
                .filter(candidate -> candidate.getPasswordHash() != null
                        && passwordEncoder.matches(request.password(), candidate.getPasswordHash()))
                .orElseThrow(() -> ApiException.unauthorized("Invalid email or password"));
        if (user.getRole() != request.role()) {
            throw ApiException.unauthorized("No account found for this role");
        }
        requireApprovedPartner(user);
        return issueTokens(user);
    }

    @Transactional(readOnly = true)
    public AuthResponse refresh(String refreshToken) {
        User user = users.findById(jwtService.parseRefreshToken(refreshToken))
                .filter(candidate -> !candidate.isErased())
                .orElseThrow(() -> ApiException.unauthorized("Session is no longer valid"));
        requireApprovedPartner(user, user.isGoogleLinked());
        return issueTokens(user);
    }

    /**
     * Signs in with a Google ID token. Creates the account on first use. Partners can sign in while
     * pending approval; they only see the dashboard and cannot go online until approved.
     */
    @Transactional
    public AuthResponse googleSignIn(GoogleSignInRequest request) {
        GoogleIdentity identity = googleTokenVerifier.verify(request.idToken());
        User user = users.findByGoogleSub(identity.sub())
                .or(() -> users.findByEmail(identity.email()))
                .orElse(null);
        if (user == null) {
            user = createGoogleUser(request.role(), identity);
        } else {
            if (user.getRole() != request.role()) {
                throw ApiException.unauthorized("No account found for this role");
            }
            if (!user.isGoogleLinked()) {
                user.linkGoogle(identity.sub());
            }
        }
        requireApprovedPartner(user, true);
        users.save(user);
        return issueTokens(user);
    }

    private User createGoogleUser(UserRole role, GoogleIdentity identity) {
        String name = identity.name() == null || identity.name().isBlank()
                ? identity.email() : requireName(identity.name());
        User user = User.fromGoogle(role, name, identity.email(), identity.sub());
        assignDisplayId(user);
        if (role == UserRole.SAHAYAK) {
            user.awaitApproval();
        }
        return user;
    }

    private void assignDisplayId(User user) {
        String prefix;
        long sequence;
        if (user.getRole() == UserRole.CUSTOMER) {
            prefix = "C";
            sequence = users.nextCustomerDisplayId();
        } else {
            prefix = "S";
            sequence = users.nextSahayakDisplayId();
        }
        user.assignDisplayId(prefix + sequence);
    }

    @Transactional(readOnly = true)
    public OtpSentResponse sendLoginOtp(String rawMobile) {
        String mobile = Validation.requireIndianMobile(rawMobile);
        users.findByMobile(mobile)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "No account found for this mobile number"));
        otpService.send(mobile, OtpPurpose.LOGIN);
        return new OtpSentResponse(properties.otp().ttl().toSeconds());
    }

    @Transactional
    public AuthResponse loginWithOtp(String rawMobile, String code) {
        String mobile = Validation.requireIndianMobile(rawMobile);
        otpService.verify(mobile, OtpPurpose.LOGIN, code);
        User user = users.findByMobile(mobile)
                .orElseThrow(() -> ApiException.notFound("No account found for this mobile number"));
        requireApprovedPartner(user);
        user.markMobileVerified();
        return issueTokens(user);
    }

    private void requireApprovedPartner(User user) {
        requireApprovedPartner(user, false);
    }

    private void requireApprovedPartner(User user, boolean allowPending) {
        if (user.getRole() != UserRole.SAHAYAK) {
            return;
        }
        switch (user.getApprovalStatus()) {
            case APPROVED -> { }
            case PENDING -> {
                if (!allowPending) {
                    throw new ApiException(HttpStatus.FORBIDDEN, "Your partner account is awaiting admin approval");
                }
            }
            case REJECTED -> throw new ApiException(HttpStatus.FORBIDDEN,
                    "Your partner application was not approved");
        }
    }

    private AuthResponse issueTokens(User user) {
        return new AuthResponse(
                jwtService.issueAccessToken(user.getId(), user.getRole(), user.getApprovalStatus()),
                jwtService.issueRefreshToken(user.getId(), user.getRole()),
                jwtService.accessTokenSeconds(),
                UserDto.from(user));
    }

    private void ensureAvailable(String mobile, String email) {
        if (users.existsByMobile(mobile)) {
            throw ApiException.conflict("An account with this mobile number already exists");
        }
        if (users.existsByEmail(email)) {
            throw ApiException.conflict("An account with this email already exists");
        }
    }

    static String requireName(String name) {
        if (name == null || name.isBlank()) {
            throw ApiException.badRequest("Name is required");
        }
        String trimmed = name.trim();
        if (trimmed.length() > MAX_NAME_LENGTH) {
            throw ApiException.badRequest("Name must be at most " + MAX_NAME_LENGTH + " characters");
        }
        return trimmed;
    }

    static void validateCoordinates(Double latitude, Double longitude) {
        if (latitude == null || latitude < -90 || latitude > 90) {
            throw ApiException.badRequest("Latitude must be between -90 and 90");
        }
        if (longitude == null || longitude < -180 || longitude > 180) {
            throw ApiException.badRequest("Longitude must be between -180 and 180");
        }
    }

    private static String trimOrNull(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }
        return value.trim();
    }
}
