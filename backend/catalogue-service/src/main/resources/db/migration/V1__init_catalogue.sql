CREATE TABLE categories (
    id          VARCHAR(64)  PRIMARY KEY,
    name        VARCHAR(120) NOT NULL,
    sort_order  INTEGER      NOT NULL DEFAULT 0,
    is_active   BOOLEAN      NOT NULL DEFAULT TRUE
);

CREATE TABLE sahayaks (
    id                VARCHAR(64)     PRIMARY KEY,
    name              VARCHAR(120)    NOT NULL,
    title             VARCHAR(160)    NOT NULL,
    short_title       VARCHAR(120)    NOT NULL,
    category_id       VARCHAR(64)     NOT NULL REFERENCES categories (id),
    experience_years  INTEGER         NOT NULL CHECK (experience_years >= 0),
    rating            NUMERIC(2, 1)   NOT NULL CHECK (rating BETWEEN 0 AND 5),
    review_count      INTEGER         NOT NULL DEFAULT 0 CHECK (review_count >= 0),
    distance_km       NUMERIC(5, 2)   NOT NULL CHECK (distance_km >= 0),
    visit_fee         INTEGER         NOT NULL CHECK (visit_fee >= 0),
    availability      VARCHAR(16)     NOT NULL CHECK (availability IN ('available', 'busy')),
    busy_until        VARCHAR(32),
    verified          BOOLEAN         NOT NULL DEFAULT FALSE,
    jobs_done         INTEGER         NOT NULL DEFAULT 0 CHECK (jobs_done >= 0),
    eta_minutes       INTEGER         NOT NULL CHECK (eta_minutes >= 0),
    about             TEXT            NOT NULL,
    lat               DOUBLE PRECISION,
    lng               DOUBLE PRECISION,
    photo_path        VARCHAR(255),
    created_at        TIMESTAMPTZ     NOT NULL DEFAULT now()
);

CREATE INDEX idx_sahayaks_category ON sahayaks (category_id);

CREATE TABLE sahayak_skills (
    sahayak_id  VARCHAR(64)  NOT NULL REFERENCES sahayaks (id) ON DELETE CASCADE,
    sort_order  INTEGER      NOT NULL,
    skill       VARCHAR(120) NOT NULL,
    PRIMARY KEY (sahayak_id, sort_order)
);

CREATE TABLE sahayak_rates (
    id          BIGSERIAL    PRIMARY KEY,
    sahayak_id  VARCHAR(64)  NOT NULL REFERENCES sahayaks (id) ON DELETE CASCADE,
    sort_order  INTEGER      NOT NULL,
    title       VARCHAR(160) NOT NULL,
    subtitle    VARCHAR(255) NOT NULL,
    price       INTEGER      NOT NULL CHECK (price >= 0),
    UNIQUE (sahayak_id, sort_order)
);

CREATE TABLE sahayak_reviews (
    id              BIGSERIAL     PRIMARY KEY,
    sahayak_id      VARCHAR(64)   NOT NULL REFERENCES sahayaks (id) ON DELETE CASCADE,
    reviewer_name   VARCHAR(120)  NOT NULL,
    rating          NUMERIC(2, 1) NOT NULL CHECK (rating BETWEEN 0 AND 5),
    comment         TEXT          NOT NULL,
    created_at      TIMESTAMPTZ   NOT NULL DEFAULT now()
);

CREATE INDEX idx_sahayak_reviews_sahayak ON sahayak_reviews (sahayak_id);

CREATE TABLE favourites (
    user_id     UUID        NOT NULL,
    sahayak_id  VARCHAR(64) NOT NULL REFERENCES sahayaks (id) ON DELETE CASCADE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, sahayak_id)
);
