package com.sahayak.catalogue.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.Instant;

@Entity
@Table(name = "sahayak_reviews")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class SahayakReview {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "sahayak_id")
    private Sahayak sahayak;

    @Column(name = "reviewer_name")
    private String reviewerName;

    private BigDecimal rating;

    private String comment;

    @Column(name = "created_at")
    private Instant createdAt;
}
