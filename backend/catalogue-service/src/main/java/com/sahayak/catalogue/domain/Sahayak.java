package com.sahayak.catalogue.domain;

import jakarta.persistence.CollectionTable;
import jakarta.persistence.Column;
import jakarta.persistence.ElementCollection;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.OneToMany;
import jakarta.persistence.OrderBy;
import jakarta.persistence.OrderColumn;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "sahayaks")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Sahayak {

    @Id
    private String id;

    private String name;

    private String title;

    @Column(name = "short_title")
    private String shortTitle;

    @Column(name = "category_id")
    private String categoryId;

    @Column(name = "experience_years")
    private int experienceYears;

    private BigDecimal rating;

    @Column(name = "review_count")
    private int reviewCount;

    @Column(name = "distance_km")
    private BigDecimal distanceKm;

    @Column(name = "visit_fee")
    private int visitFee;

    @Enumerated(EnumType.STRING)
    private Availability availability;

    @Column(name = "busy_until")
    private String busyUntil;

    private boolean verified;

    @Column(name = "jobs_done")
    private int jobsDone;

    @Column(name = "eta_minutes")
    private int etaMinutes;

    private String about;

    private Double lat;

    private Double lng;

    @Column(name = "photo_path")
    private String photoPath;

    @Column(name = "last_seen_at")
    private Instant lastSeenAt;

    @ElementCollection(fetch = FetchType.LAZY)
    @CollectionTable(name = "sahayak_skills", joinColumns = @JoinColumn(name = "sahayak_id"))
    @OrderColumn(name = "sort_order")
    @Column(name = "skill")
    private List<String> skills = new ArrayList<>();

    @OneToMany(mappedBy = "sahayak", fetch = FetchType.LAZY)
    @OrderBy("sortOrder ASC")
    private List<SahayakRate> rates = new ArrayList<>();

    @OneToMany(mappedBy = "sahayak", fetch = FetchType.LAZY)
    @OrderBy("createdAt DESC")
    private List<SahayakReview> reviews = new ArrayList<>();

    @Enumerated(EnumType.STRING)
    @Column(name = "listing_status")
    private ListingStatus listingStatus;

    public Sahayak(String id, String name, String categoryId, int visitFee, Double lat, Double lng) {
        this.id = id;
        this.listingStatus = ListingStatus.PENDING_ACCEPTANCE;
        this.availability = Availability.available;
        this.verified = true;
        this.title = "Home service professional";
        this.shortTitle = "Professional";
        this.about = "";
        this.rating = BigDecimal.ZERO;
        this.distanceKm = BigDecimal.ZERO;
        this.etaMinutes = 30;
        applyPartnerDetails(name, categoryId, visitFee, lat, lng);
    }

    public void applyPartnerDetails(String name, String categoryId, int visitFee, Double lat, Double lng) {
        this.name = name;
        this.categoryId = categoryId;
        this.visitFee = visitFee;
        this.lat = lat;
        this.lng = lng;
    }

    public void updateProfile(String about, List<String> skills) {
        this.about = about;
        this.skills.clear();
        this.skills.addAll(skills);
    }

    public void applyRating(BigDecimal average, int count) {
        this.rating = average;
        this.reviewCount = count;
    }

    public void accept() {
        this.listingStatus = ListingStatus.ACTIVE;
    }

    public void markDeleted() {
        this.listingStatus = ListingStatus.DELETED;
    }

    public void heartbeat(Instant now) {
        this.lastSeenAt = now;
    }

    public boolean isListed() {
        return listingStatus == ListingStatus.ACTIVE;
    }
}
