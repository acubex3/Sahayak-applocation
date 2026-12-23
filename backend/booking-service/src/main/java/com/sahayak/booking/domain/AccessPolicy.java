package com.sahayak.booking.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "access_policy")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AccessPolicy {
    @Id
    private String id;

    @Column(name = "client_booking_free_enabled", nullable = false)
    private boolean clientBookingFreeEnabled;
    @Column(name = "client_booking_free_limit", nullable = false)
    private int clientBookingFreeLimit;
    @Column(name = "sahayak_booking_free_enabled", nullable = false)
    private boolean sahayakBookingFreeEnabled;
    @Column(name = "sahayak_booking_free_limit", nullable = false)
    private int sahayakBookingFreeLimit;
    @Column(name = "live_work_post_free_enabled", nullable = false)
    private boolean liveWorkPostFreeEnabled;
    @Column(name = "live_work_post_free_limit", nullable = false)
    private int liveWorkPostFreeLimit;
    @Column(name = "live_work_accept_free_enabled", nullable = false)
    private boolean liveWorkAcceptFreeEnabled;
    @Column(name = "live_work_accept_free_limit", nullable = false)
    private int liveWorkAcceptFreeLimit;

    public static AccessPolicy defaults() {
        AccessPolicy policy = new AccessPolicy();
        policy.id = "default";
        policy.clientBookingFreeLimit = 3;
        policy.sahayakBookingFreeEnabled = true;
        policy.sahayakBookingFreeLimit = 3;
        policy.liveWorkAcceptFreeEnabled = true;
        policy.liveWorkAcceptFreeLimit = 3;
        return policy;
    }

    public void configure(boolean clientBookingEnabled, int clientBookingLimit,
                          boolean sahayakBookingEnabled, int sahayakBookingLimit,
                          boolean liveWorkPostEnabled, int liveWorkPostLimit,
                          boolean liveWorkAcceptEnabled, int liveWorkAcceptLimit) {
        clientBookingFreeEnabled = clientBookingEnabled;
        clientBookingFreeLimit = clientBookingLimit;
        sahayakBookingFreeEnabled = sahayakBookingEnabled;
        sahayakBookingFreeLimit = sahayakBookingLimit;
        liveWorkPostFreeEnabled = liveWorkPostEnabled;
        liveWorkPostFreeLimit = liveWorkPostLimit;
        liveWorkAcceptFreeEnabled = liveWorkAcceptEnabled;
        liveWorkAcceptFreeLimit = liveWorkAcceptLimit;
    }
}
