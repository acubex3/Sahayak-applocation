package com.sahayak.admin.web;

import com.sahayak.admin.domain.AppRuntimeConfig;
import com.sahayak.admin.domain.AppRuntimeConfigRepository;
import com.sahayak.admin.domain.AdminActivity;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.service.AdminAccess;
import com.sahayak.admin.service.AppConfigSecretCipher;
import com.sahayak.admin.service.RazorpayKeyId;
import com.sahayak.admin.service.RazorpaySecrets;
import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.web.dto.AppConfigDtos;
import com.sahayak.admin.web.dto.AppConfigDtos.AdminConfig;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

import java.time.Instant;

@RestController
@RequiredArgsConstructor
public class AppConfigController {
    private final AppRuntimeConfigRepository repository;
    private final AdminAccess access;
    private final AppConfigSecretCipher secretCipher;
    private final RazorpaySecrets razorpaySecrets;
    private final AdminActivityRepository activity;

    @GetMapping("/app/config")
    public ApiResponse<AppConfigDtos.PublicConfig> publicConfig() {
        AppRuntimeConfig c = repository.findById("default").orElseGet(AppRuntimeConfig::defaults);
        return ApiResponse.ok(publicDto(c));
    }

    @GetMapping("/api/v1/app/config")
    public ApiResponse<AppConfigDtos.PublicConfig> publicApiConfig() {
        return publicConfig();
    }

    @GetMapping("/api/v1/admin/app-config")
    public ApiResponse<AdminConfig> adminConfig(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        AppRuntimeConfig c = repository.findById("default").orElseGet(AppRuntimeConfig::defaults);
        return ApiResponse.ok(adminDto(c));
    }

    @PutMapping("/api/v1/admin/app-config")
    public ApiResponse<AppConfigDtos.PublicConfig> updateConfig(@AuthenticationPrincipal AdminPrincipal admin,
                                                                @Valid @RequestBody AppConfigDtos.ConfigRequest request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        validatePaymentConfig(request.payment());
        AppRuntimeConfig c = repository.findById("default").orElseGet(AppRuntimeConfig::defaults);
        c.update(request, secretCipher);
        c = repository.save(c);
        activity.save(new AdminActivity(admin.id(), admin.email(), "APP_CONFIG_UPDATED",
                "APP_CONFIG", "default", "Runtime configuration updated"));
        return ApiResponse.ok(publicDto(c), "App configuration updated");
    }

    @PostMapping("/api/v1/admin/app-config/booking-platform-charge/publish")
    public ApiResponse<AppConfigDtos.PublicConfig> publishBookingPlatformCharge(
            @AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        AppRuntimeConfig c = repository.findById("default").orElseGet(AppRuntimeConfig::defaults);
        if (c.getBookingPlatformChargeDraft() == null || c.getBookingPlatformChargeDraft() <= 0) {
            throw com.sahayak.common.error.ApiException.badRequest(
                    "Save a positive booking platform charge before publishing");
        }
        c.publishBookingPlatformCharge(Instant.now());
        c = repository.save(c);
        activity.save(new AdminActivity(admin.id(), admin.email(), "BOOKING_PLATFORM_CHARGE_PUBLISHED",
                "APP_CONFIG", "default", "Booking platform charge published"));
        return ApiResponse.ok(publicDto(c), "Booking platform charge published");
    }

    private void validatePaymentConfig(AppConfigDtos.PaymentConfigRequest payment) {
        if (!payment.enabled() || !"ONLINE".equals(payment.mode())) {
            return;
        }
        if (!"RAZORPAY".equals(payment.gateway())) {
            throw new com.sahayak.common.error.ApiException(
                    org.springframework.http.HttpStatus.BAD_REQUEST,
                    "ONLINE mode requires the Razorpay gateway");
        }
        AppRuntimeConfig c = repository.findById("default").orElseGet(AppRuntimeConfig::defaults);
        if ((payment.keySecret() == null || payment.keySecret().isBlank())
                && !razorpaySecrets.hasKeySecret(c.getKeySecret())) {
            throw com.sahayak.common.error.ApiException.badRequest(
                    "Configure RAZORPAY_KEY_SECRET on the backend before enabling ONLINE payments");
        }
        String expectedPrefix = payment.testMode() ? "rzp_test_" : "rzp_live_";
        if (!RazorpayKeyId.VALUE.startsWith(expectedPrefix)) {
            throw com.sahayak.common.error.ApiException.badRequest(payment.testMode()
                    ? "Test Mode requires a Razorpay test Key ID"
                    : "Live Mode requires a Razorpay live Key ID");
        }
    }

    private static AppConfigDtos.PublicConfig publicDto(AppRuntimeConfig c) {
        AppConfigDtos.PaymentPublicConfig payment = new AppConfigDtos.PaymentPublicConfig(
                c.isPaymentEnabled(), c.getPaymentMode(), c.getPaymentGateway(), RazorpayKeyId.VALUE,
                c.isPaymentTestMode());
        return new AppConfigDtos.PublicConfig(payment, adDto(c), liveDto(c), generalDto(c));
    }

    private AdminConfig adminDto(AppRuntimeConfig c) {
        AppConfigDtos.PaymentAdminConfig payment = new AppConfigDtos.PaymentAdminConfig(
                c.isPaymentEnabled(), c.getPaymentMode(), c.getPaymentGateway(), RazorpayKeyId.VALUE,
                razorpaySecrets.hasKeySecret(c.getKeySecret()),
                razorpaySecrets.hasWebhookSecret(c.getWebhookSecret()),
                c.isPaymentTestMode());
        return new AdminConfig(payment, adDto(c), liveDto(c), adminGeneralDto(c));
    }

    private static AppConfigDtos.GeneralConfig generalDto(AppRuntimeConfig c) {
        return new AppConfigDtos.GeneralConfig(c.getLatestAndroidVersion(),
                c.getMinSupportedAndroidVersion(), c.getSupportEmail(), c.getSupportPhone(),
                c.getActiveCities(), null,
                c.getBookingPlatformChargePublished(),
                c.getBookingPlatformChargePublishedAt() == null ? null
                        : c.getBookingPlatformChargePublishedAt().toString());
    }

    private static AppConfigDtos.GeneralConfig adminGeneralDto(AppRuntimeConfig c) {
        return new AppConfigDtos.GeneralConfig(c.getLatestAndroidVersion(),
                c.getMinSupportedAndroidVersion(), c.getSupportEmail(), c.getSupportPhone(),
                c.getActiveCities(), c.getBookingPlatformChargeDraft(),
                c.getBookingPlatformChargePublished(),
                c.getBookingPlatformChargePublishedAt() == null ? null
                        : c.getBookingPlatformChargePublishedAt().toString());
    }

    private static AppConfigDtos.AdConfig adDto(AppRuntimeConfig c) {
        return new AppConfigDtos.AdConfig(c.isAdsEnabled(), c.getAdProvider(), c.getBannerAdUnitId(),
                c.getInterstitialAdUnitId(), c.getRewardedAdUnitId(), c.getNativeAdUnitId(),
                c.getAppOpenAdUnitId(), c.isBannerEnabled(), c.isInterstitialEnabled(),
                c.isRewardedEnabled(), c.isNativeEnabled(), c.isAppOpenEnabled(),
                c.getInterstitialFrequency(), c.getRewardedFrequency(), c.isAdTestMode());
    }

    private static AppConfigDtos.LiveJobConfig liveDto(AppRuntimeConfig c) {
        return new AppConfigDtos.LiveJobConfig(c.isLiveJobFreeEnabled(), c.getLiveJobPrice(),
                c.isLiveJobSubscriptionRequired(), c.isLiveJobOfferEnabled(),
                c.getLiveJobOfferType(), c.getLiveJobOfferValue(),
                c.getLiveJobOfferStartDate(), c.getLiveJobOfferEndDate());
    }
}
