package com.sahayak.admin.web.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.Size;
import jakarta.validation.Valid;

public final class AppConfigDtos {
    private AppConfigDtos() {}

    public record PaymentConfigRequest(
            boolean enabled,
            @NotBlank @Pattern(regexp = "FREE|ONLINE|PAY_AFTER_SERVICE") String mode,
            @NotBlank @Pattern(regexp = "RAZORPAY|CASHFREE|PHONEPE|STRIPE") String gateway,
            String keyId,
            String keySecret,
            String webhookSecret,
            boolean testMode) {}
    public record AdConfig(boolean enabled, String provider, String bannerAdUnitId,
                           String interstitialAdUnitId, String rewardedAdUnitId,
                           String nativeAdUnitId, String appOpenAdUnitId,
                           boolean bannerEnabled, boolean interstitialEnabled,
                           boolean rewardedEnabled, boolean nativeEnabled,
                           boolean appOpenEnabled,
                           @NotNull @Min(1) @Max(100) Integer interstitialFrequency,
                           @NotNull @Min(1) @Max(100) Integer rewardedFrequency,
                           boolean testMode) {}
    public record LiveJobConfig(boolean freeEnabled, @Min(0) Integer liveJobPrice,
                                boolean subscriptionRequired, boolean offerEnabled,
                                @Pattern(regexp = "FREE_ACCESS|DISCOUNT") String offerType,
                                @Min(0) Integer offerValue,
                                @Pattern(regexp = "^$|^\\d{4}-\\d{2}-\\d{2}$") String offerStartDate,
                                @Pattern(regexp = "^$|^\\d{4}-\\d{2}-\\d{2}$") String offerEndDate) {}
    public record GeneralConfig(@Size(max = 32) String latestAndroidVersion,
                                @Size(max = 32) String minSupportedVersion,
                                @Email @Size(max = 255) String supportEmail,
                                @Size(max = 32) String supportPhone,
                                @Size(max = 1000) String activeCities,
                                @Min(0) Integer bookingPlatformChargeDraft,
                                @Min(0) Integer bookingPlatformChargePublished,
                                String bookingPlatformChargePublishedAt) {
        public GeneralConfig(String latestAndroidVersion, String minSupportedVersion,
                             String supportEmail, String supportPhone, String activeCities) {
            this(latestAndroidVersion, minSupportedVersion, supportEmail, supportPhone,
                    activeCities, null, null, null);
        }
    }
    public record ConfigRequest(
            @Valid @NotNull PaymentConfigRequest payment,
            @Valid @NotNull AdConfig ads,
            @Valid LiveJobConfig liveJobs,
            @Valid GeneralConfig general) {
        public ConfigRequest(PaymentConfigRequest payment, AdConfig ads, LiveJobConfig liveJobs) {
            this(payment, ads, liveJobs, null);
        }
    }
    public record PublicConfig(PaymentPublicConfig payment, AdConfig ads, LiveJobConfig liveJobs,
                               GeneralConfig general) {}
    public record AdminConfig(PaymentAdminConfig payment, AdConfig ads, LiveJobConfig liveJobs,
                              GeneralConfig general) {}
    public record PaymentPublicConfig(boolean enabled, String mode, String gateway, String keyId, boolean testMode) {}
    public record PaymentAdminConfig(boolean enabled, String mode, String gateway, String keyId,
                                     boolean keySecretConfigured, boolean webhookSecretConfigured,
                                     boolean testMode) {}
}
