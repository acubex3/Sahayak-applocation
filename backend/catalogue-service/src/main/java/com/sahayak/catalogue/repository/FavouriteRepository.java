package com.sahayak.catalogue.repository;

import com.sahayak.catalogue.domain.Favourite;
import com.sahayak.catalogue.domain.FavouriteId;
import com.sahayak.catalogue.domain.Sahayak;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.List;
import java.util.UUID;

public interface FavouriteRepository extends JpaRepository<Favourite, FavouriteId> {

    @Query("select s from Sahayak s where s.id in "
            + "(select f.id.sahayakId from Favourite f where f.id.userId = :userId) "
            + "and s.listingStatus = com.sahayak.catalogue.domain.ListingStatus.ACTIVE order by s.name asc")
    List<Sahayak> findFavouriteSahayaks(UUID userId);
}
