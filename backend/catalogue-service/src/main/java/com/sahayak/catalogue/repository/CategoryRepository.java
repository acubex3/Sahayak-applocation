package com.sahayak.catalogue.repository;

import com.sahayak.catalogue.domain.Category;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface CategoryRepository extends JpaRepository<Category, String> {

    List<Category> findByActiveTrueOrderBySortOrderAsc();
}
