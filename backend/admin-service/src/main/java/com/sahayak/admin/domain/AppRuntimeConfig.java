package com.sahayak.admin.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "app_runtime_config")
@Getter
@NoArgsConstructor
public class AppRuntimeConfig {
    @Id
    private String id;

    @Column(name = "payment_enabled", nullable = false)
    private boolean paymentEnabled;

    @Column(name = "payment_mode", nullable = false, length = 32)
    private String paymentMode = "PAY_AFTER_SERVICE";

    @Column(name = "payment_gateway", nullable = false, length = 32)
    private String paymentGateway = "RAZORPAY";

    @Column(name = "key_id", length = 255)
    private String keyId;

    @Column(name = "key_secret", length = 1000)
    private String keySecret;

    @Column(name = "webhook_secret", length = 1000)
    private String webhookSecret;

    @Column(name = "payment_test_mode", nullable = false)
    private boolean paymentTestMode = true;

    @Column(name = "ads_enabled", nullable = false)
    private boolean adsEnabled;

    @Column(name = "ad_provider", nullable = false, length = 32)
    private String adProvider = "NONE";

    private String bannerAdUnitId;
    private String interstitialAdUnitId;
    private String rewardedAdUnitId;
    private String nativeAdUnitId;
    private String appOpenAdUnitId;
    private boolean bannerEnabled;
    private boolean interstitialEnabled;
    private boolean rewardedEnabled;
    private boolean nativeEnabled;
    private boolean appOpenEnabled;
    private Integer interstitialFrequency = 5;
    private Integer rewardedFrequency = 1;
    private boolean adTestMode = true;
    private boolean liveJobFreeEnabled = true;
    private Integer liveJobPrice;
    private boolean liveJobSubscriptionRequired;
    private boolean liveJobOfferEnabled;
    private String liveJobOfferType;
    private Integer liveJobOfferValue;
    private String liveJobOfferStartDate;
    private String liveJobOfferEndDate;
    private String latestAndroidVersion = "";
    private String minSupportedAndroidVersion = "";
    private String supportEmail = "help.sahayakservice@gmail.com";
    private String supportPhone = "8147159681";
    private String activeCities = "";
    private Integer bookingPlatformChargeDraft;
    private Integer bookingPlatformChargePublished;
    private java.time.Instant bookingPlatformChargePublishedAt;

    public static AppRuntimeConfig defaults() {
        AppRuntimeConfig c = new AppRuntimeConfig();
        c.id = "default";
        c.paymentEnabled = true;
        c.paymentMode = "PAY_AFTER_SERVICE";
        c.paymentGateway = "RAZORPAY";
        c.adsEnabled = false;
        c.adProvider = "NONE";
        c.bannerEnabled = false;
        c.interstitialEnabled = false;
        c.rewardedEnabled = false;
        c.nativeEnabled = false;
        c.appOpenEnabled = false;
        c.interstitialFrequency = 5;
        c.rewardedFrequency = 1;
        c.paymentTestMode = true;
        c.adTestMode = true;
        c.supportPhone = "8147159681";
        return c;
    }

    public void update(com.sahayak.admin.web.dto.AppConfigDtos.ConfigRequest r,
                       com.sahayak.admin.service.AppConfigSecretCipher secretCipher) {
        paymentEnabled = r.payment().enabled();
        paymentMode = r.payment().mode();
        paymentGateway = r.payment().gateway();
        keyId = r.payment().keyId();
        if (r.payment().keySecret() != null && !r.payment().keySecret().isBlank()) {
            keySecret = secretCipher.encrypt(r.payment().keySecret());
        } else if (keySecret != null && !secretCipher.isEncrypted(keySecret)) {
            keySecret = secretCipher.encrypt(keySecret);
        }
        if (r.payment().webhookSecret() != null && !r.payment().webhookSecret().isBlank()) {
            webhookSecret = secretCipher.encrypt(r.payment().webhookSecret());
        } else if (webhookSecret != null && !secretCipher.isEncrypted(webhookSecret)) {
            webhookSecret = secretCipher.encrypt(webhookSecret);
        }
        paymentTestMode = r.payment().testMode();
        adsEnabled = r.ads().enabled();
        adProvider = r.ads().provider();
        bannerAdUnitId = r.ads().bannerAdUnitId();
        interstitialAdUnitId = r.ads().interstitialAdUnitId();
        rewardedAdUnitId = r.ads().rewardedAdUnitId();
        nativeAdUnitId = r.ads().nativeAdUnitId();
        appOpenAdUnitId = r.ads().appOpenAdUnitId();
        bannerEnabled = r.ads().bannerEnabled();
        interstitialEnabled = r.ads().interstitialEnabled();
        rewardedEnabled = r.ads().rewardedEnabled();
        nativeEnabled = r.ads().nativeEnabled();
        appOpenEnabled = r.ads().appOpenEnabled();
        interstitialFrequency = r.ads().interstitialFrequency();
        rewardedFrequency = r.ads().rewardedFrequency();
        adTestMode = r.ads().testMode();
        if (r.liveJobs() != null) {
            liveJobFreeEnabled = r.liveJobs().freeEnabled();
            liveJobPrice = r.liveJobs().liveJobPrice();
            liveJobSubscriptionRequired = r.liveJobs().subscriptionRequired();
            liveJobOfferEnabled = r.liveJobs().offerEnabled();
            liveJobOfferType = r.liveJobs().offerType();
            liveJobOfferValue = r.liveJobs().offerValue();
            liveJobOfferStartDate = r.liveJobs().offerStartDate();
            liveJobOfferEndDate = r.liveJobs().offerEndDate();
        }
        if (r.general() != null) {
            latestAndroidVersion = valueOrEmpty(r.general().latestAndroidVersion());
            minSupportedAndroidVersion = valueOrEmpty(r.general().minSupportedVersion());
            supportEmail = valueOrEmpty(r.general().supportEmail());
            supportPhone = valueOrEmpty(r.general().supportPhone());
            activeCities = valueOrEmpty(r.general().activeCities());
            bookingPlatformChargeDraft = r.general().bookingPlatformChargeDraft();
        }
    }

    public void publishBookingPlatformCharge(java.time.Instant now) {
        bookingPlatformChargePublished = bookingPlatformChargeDraft;
        bookingPlatformChargePublishedAt = now;
    }

    private static String valueOrEmpty(String value) {
        return value == null ? "" : value.trim();
    }
}
