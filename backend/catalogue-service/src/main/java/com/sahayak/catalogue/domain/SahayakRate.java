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

@Entity
@Table(name = "sahayak_rates")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class SahayakRate {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "sahayak_id")
    private Sahayak sahayak;

    @Column(name = "sort_order")
    private int sortOrder;

    private String title;

    private String subtitle;

    private int price;

    @Column(name = "partner_approved", nullable = false)
    private boolean partnerApproved;

    public SahayakRate(Sahayak sahayak, int sortOrder, String title, String subtitle, int price) {
        this.sahayak = sahayak;
        this.sortOrder = sortOrder;
        approve(title, subtitle, price);
    }

    public void approve(String title, String subtitle, int price) {
        this.title = title;
        this.subtitle = subtitle;
        this.price = price;
        this.partnerApproved = true;
    }
}
