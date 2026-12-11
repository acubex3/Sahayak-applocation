package com.sahayak.booking.repository;

import com.sahayak.booking.domain.InvoiceSetting;
import org.springframework.data.jpa.repository.JpaRepository;

public interface InvoiceSettingRepository extends JpaRepository<InvoiceSetting, String> {
}
