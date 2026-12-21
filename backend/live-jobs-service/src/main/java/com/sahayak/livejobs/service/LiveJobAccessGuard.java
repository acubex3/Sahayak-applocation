package com.sahayak.livejobs.service;

import com.sahayak.livejobs.client.BookingAccessClient;
import org.springframework.stereotype.Component;

import java.util.UUID;

@Component
public class LiveJobAccessGuard {

    private final BookingAccessClient bookingAccess;

    public LiveJobAccessGuard(BookingAccessClient bookingAccess) {
        this.bookingAccess = bookingAccess;
    }

    public boolean requireCanPost(UUID userId) {
        return bookingAccess.consumeLiveWorkAccess(userId, "LIVE_WORK_POST");
    }

    public boolean requireCanAccept(UUID userId) {
        return bookingAccess.consumeLiveWorkAccess(userId, "LIVE_WORK_ACCEPT");
    }
}
