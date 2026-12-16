package com.sahayak.livejobs.service;

import com.sahayak.common.error.ApiException;
import com.sahayak.livejobs.client.AppRuntimeConfigClient;
import com.sahayak.livejobs.client.BookingAccessClient;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;

import java.time.Clock;
import java.time.LocalDate;
import java.util.UUID;

@Component
public class LiveJobAccessGuard {

    private final AppRuntimeConfigClient appConfig;
    private final BookingAccessClient bookingAccess;
    private final Clock clock;

    public LiveJobAccessGuard(
            AppRuntimeConfigClient appConfig,
            BookingAccessClient bookingAccess,
            Clock clock) {
        this.appConfig = appConfig;
        this.bookingAccess = bookingAccess;
        this.clock = clock;
    }

    public boolean requireCanPost(UUID userId) {
        AppRuntimeConfigClient.LiveJobAccessConfig config = appConfig.liveJobAccess();
        LocalDate today = LocalDate.now(clock);
        if (config.liveJobPrice() != null && config.liveJobPrice() < 0) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Live Job posting price is invalid");
        }
        boolean promotionalAccess = config.promotionalAccessActive(today);
        if (config.freeEnabled() || promotionalAccess) {
            return promotionalAccess;
        }
        if (config.subscriptionRequired()) {
            if (bookingAccess.hasActiveAccess(userId)) {
                return false;
            }
            throw new ApiException(HttpStatus.FORBIDDEN,
                    "An active Sahayak subscription is required to post a Live Job");
        }
        if (config.liveJobPrice() != null && config.liveJobPrice() > 0) {
            throw new ApiException(HttpStatus.PAYMENT_REQUIRED,
                    "A Live Job posting fee is required; online posting payments are not configured");
        }
        throw new ApiException(HttpStatus.FORBIDDEN,
                "Live Job posting is currently disabled");
    }
}
