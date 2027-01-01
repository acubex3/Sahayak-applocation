CREATE TABLE live_job_user_blocks (
    id               UUID PRIMARY KEY,
    blocker_id       UUID NOT NULL,
    blocked_user_id  UUID NOT NULL,
    blocked_user_name VARCHAR(120) NOT NULL,
    created_at       TIMESTAMPTZ NOT NULL,
    CONSTRAINT uq_live_job_user_block UNIQUE (blocker_id, blocked_user_id),
    CONSTRAINT ck_live_job_user_block_not_self CHECK (blocker_id <> blocked_user_id)
);

CREATE INDEX idx_live_job_user_blocks_target
    ON live_job_user_blocks (blocked_user_id);
