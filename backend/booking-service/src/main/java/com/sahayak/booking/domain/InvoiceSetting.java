package com.sahayak.booking.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;

@Entity
@Table(name = "invoice_settings")
@Getter
@NoArgsConstructor
public class InvoiceSetting {
    @Id
    @Column(name = "setting_key")
    private String key;
    @Column(name = "setting_value")
    private String value;
    @Column(name = "updated_at")
    private Instant updatedAt;

    public InvoiceSetting(String key, String value, Instant now) {
        this.key = key;
        this.value = value;
        this.updatedAt = now;
    }

    public void change(String value, Instant now) {
        this.value = value;
        this.updatedAt = now;
    }
}
