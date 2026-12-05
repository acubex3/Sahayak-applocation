package com.sahayak.catalogue.service;

import com.sahayak.catalogue.domain.Favourite;
import com.sahayak.catalogue.domain.FavouriteId;
import com.sahayak.catalogue.repository.FavouriteRepository;
import com.sahayak.catalogue.repository.SahayakRepository;
import com.sahayak.catalogue.web.dto.CatalogueDtos.SahayakSummaryDto;
import com.sahayak.common.error.ApiException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
public class FavouriteService {

    private final FavouriteRepository favouriteRepository;
    private final SahayakRepository sahayakRepository;

    public FavouriteService(FavouriteRepository favouriteRepository, SahayakRepository sahayakRepository) {
        this.favouriteRepository = favouriteRepository;
        this.sahayakRepository = sahayakRepository;
    }

    @Transactional(readOnly = true)
    public List<SahayakSummaryDto> list(UUID userId) {
        return favouriteRepository.findFavouriteSahayaks(userId).stream()
                .map(SahayakSummaryDto::from)
                .toList();
    }

    /** Idempotent: adding an existing favourite is a no-op. */
    @Transactional
    public void add(UUID userId, String sahayakId) {
        if (!sahayakRepository.existsById(sahayakId)) {
            throw ApiException.notFound("Sahayak not found");
        }
        FavouriteId id = new FavouriteId(userId, sahayakId);
        if (!favouriteRepository.existsById(id)) {
            favouriteRepository.save(new Favourite(id));
        }
    }

    /** Idempotent: removing a missing favourite is a no-op. */
    @Transactional
    public void remove(UUID userId, String sahayakId) {
        favouriteRepository.deleteById(new FavouriteId(userId, sahayakId));
    }
}
