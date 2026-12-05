package com.sahayak.booking.repository;

import com.sahayak.booking.domain.PartnerWorkingHours;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface PartnerWorkingHoursRepository extends JpaRepository<PartnerWorkingHours, UUID> {

    List<PartnerWorkingHours> findBySahayakIdOrderByWeekdayAsc(String sahayakId);

    void deleteBySahayakId(String sahayakId);
}
