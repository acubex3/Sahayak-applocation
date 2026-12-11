package com.sahayak.auth.web;

import com.sahayak.auth.security.SecurityUtils;
import com.sahayak.auth.service.ProfileService;
import com.sahayak.auth.web.dto.AuthDtos.CompleteProfileRequest;
import com.sahayak.auth.web.dto.AuthDtos.DocumentResponse;
import com.sahayak.auth.web.dto.AuthDtos.MobileChangeVerifyRequest;
import com.sahayak.auth.web.dto.AuthDtos.OtpSendRequest;
import com.sahayak.auth.web.dto.AuthDtos.OtpSentResponse;
import com.sahayak.auth.web.dto.AuthDtos.PhotoResponse;
import com.sahayak.auth.web.dto.AuthDtos.ProfileUpdateRequest;
import com.sahayak.auth.web.dto.UserDto;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaTypeFactory;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/v1/profile")
@RequiredArgsConstructor
public class ProfileController {

    private final ProfileService profileService;

    @GetMapping
    public ApiResponse<UserDto> getProfile(Authentication authentication) {
        return ApiResponse.ok(profileService.getProfile(SecurityUtils.currentUserId(authentication)));
    }

    @PutMapping
    public ApiResponse<UserDto> updateProfile(Authentication authentication,
                                              @RequestBody ProfileUpdateRequest request) {
        return ApiResponse.ok(profileService.updateProfile(SecurityUtils.currentUserId(authentication), request),
                "Profile updated");
    }

    @PostMapping(value = "/photo", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ApiResponse<PhotoResponse> uploadPhoto(Authentication authentication,
                                                  @RequestParam("file") MultipartFile file) {
        return ApiResponse.ok(profileService.uploadPhoto(SecurityUtils.currentUserId(authentication), file));
    }

    @GetMapping("/photo")
    public ResponseEntity<Resource> ownPhoto(Authentication authentication) {
        Resource photo = profileService.adminPartnerPhoto(SecurityUtils.currentUserId(authentication));
        return ResponseEntity.ok()
                .cacheControl(CacheControl.noStore())
                .contentType(MediaTypeFactory.getMediaType(photo).orElseThrow())
                .body(photo);
    }

    @DeleteMapping("/photo")
    public ApiResponse<Void> removePhoto(Authentication authentication) {
        profileService.removePhoto(SecurityUtils.currentUserId(authentication));
        return ApiResponse.ok(null, "Profile photo removed");
    }

    @PostMapping("/complete")
    public ApiResponse<UserDto> completeProfile(Authentication authentication,
                                                @Valid @RequestBody CompleteProfileRequest request) {
        return ApiResponse.ok(
                profileService.completeProfile(SecurityUtils.currentUserId(authentication), request),
                "Profile completed");
    }

    @PostMapping(value = "/documents", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ApiResponse<DocumentResponse> uploadDocument(Authentication authentication,
                                                        @RequestParam("file") MultipartFile file) {
        return ApiResponse.ok(profileService.uploadDocument(SecurityUtils.currentUserId(authentication), file));
    }

    @PostMapping("/mobile-change/otp")
    public ApiResponse<OtpSentResponse> requestMobileChangeOtp(Authentication authentication,
                                                               @Valid @RequestBody OtpSendRequest request) {
        return ApiResponse.ok(
                profileService.requestMobileChangeOtp(SecurityUtils.currentUserId(authentication), request.mobile()),
                "OTP sent");
    }

    @PostMapping("/mobile-change/verify")
    public ApiResponse<UserDto> verifyMobileChange(Authentication authentication,
                                                   @Valid @RequestBody MobileChangeVerifyRequest request) {
        return ApiResponse.ok(
                profileService.verifyMobileChange(SecurityUtils.currentUserId(authentication),
                        request.mobile(), request.code()),
                "Mobile number updated");
    }
}
