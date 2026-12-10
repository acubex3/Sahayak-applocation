package com.sahayak.catalogue.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "categories")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Category {

    @Id
    private String id;

    private String name;

    @Column(name = "sort_order")
    private int sortOrder;

    @Column(name = "is_active")
    private boolean active;

    @Column(name = "default_visit_fee")
    private int defaultVisitFee;

    /** Standard price suggested to partners of this category; they may accept it or propose their own. */
    @Column(name = "service_charge")
    private int serviceCharge;

    public void updateServiceCharge(int serviceCharge) {
        this.serviceCharge = serviceCharge;
    }
}
