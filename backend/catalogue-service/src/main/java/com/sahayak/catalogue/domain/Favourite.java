package com.sahayak.catalogue.domain;

import jakarta.persistence.Column;
import jakarta.persistence.EmbeddedId;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;

@Entity
@Table(name = "favourites")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Favourite {

    @EmbeddedId
    private FavouriteId id;

    @Column(name = "created_at", insertable = false, updatable = false)
    private Instant createdAt;

    public Favourite(FavouriteId id) {
        this.id = id;
    }
}
