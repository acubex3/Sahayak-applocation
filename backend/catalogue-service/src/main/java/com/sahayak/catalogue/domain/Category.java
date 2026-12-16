package com.sahayak.catalogue.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.util.ArrayList;
import java.util.List;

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

    @Column(length = 500, nullable = false)
    private String description = "";

    @Column(columnDefinition = "text", nullable = false)
    private String subcategories = "";

    public Category(String id, String name, int sortOrder, String description, List<String> subcategories) {
        this.id = id;
        this.name = name;
        this.sortOrder = sortOrder;
        this.active = true;
        this.description = description;
        this.subcategories = String.join(",", subcategories);
    }

    public void updateServiceCharge(int serviceCharge) {
        this.serviceCharge = serviceCharge;
    }

    public void updateActive(boolean active) {
        this.active = active;
    }

    public void updateDetails(String name, String description, List<String> subcategories) {
        this.name = name;
        this.description = description;
        this.subcategories = String.join(",", subcategories);
    }

    public List<String> getSubcategoryList() {
        if (subcategories == null || subcategories.isBlank()) {
            return List.of();
        }
        List<String> items = new ArrayList<>();
        for (String item : subcategories.split(",")) {
            if (!item.isBlank()) {
                items.add(item.trim());
            }
        }
        return List.copyOf(items);
    }
}
