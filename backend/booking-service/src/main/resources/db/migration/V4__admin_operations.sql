-- Support tickets gain the staff workflow: requester identity, priority, assignee, booking link and messages.
ALTER TABLE support_tickets ALTER COLUMN user_id DROP NOT NULL;
ALTER TABLE support_tickets ALTER COLUMN status TYPE VARCHAR(32);
ALTER TABLE support_tickets ADD COLUMN requester_type VARCHAR(16) NOT NULL DEFAULT 'CUSTOMER';
ALTER TABLE support_tickets ADD COLUMN requester_name VARCHAR(120) NOT NULL DEFAULT '';
ALTER TABLE support_tickets ADD COLUMN requester_id VARCHAR(64);
ALTER TABLE support_tickets ADD COLUMN priority VARCHAR(16) NOT NULL DEFAULT 'MEDIUM';
ALTER TABLE support_tickets ADD COLUMN assigned_staff VARCHAR(120);
ALTER TABLE support_tickets ADD COLUMN booking_id UUID;
ALTER TABLE support_tickets ADD COLUMN updated_at TIMESTAMPTZ;
UPDATE support_tickets SET updated_at = created_at, requester_id = user_id::text WHERE updated_at IS NULL;
ALTER TABLE support_tickets ALTER COLUMN updated_at SET NOT NULL;

CREATE INDEX idx_support_tickets_status ON support_tickets (status, created_at DESC);

CREATE TABLE support_ticket_messages (
    id             BIGSERIAL PRIMARY KEY,
    ticket_id      UUID NOT NULL REFERENCES support_tickets (id),
    sender_name    VARCHAR(160) NOT NULL,
    sender_type    VARCHAR(16) NOT NULL,
    body           TEXT NOT NULL,
    internal       BOOLEAN NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_support_ticket_messages_ticket ON support_ticket_messages (ticket_id, id);

CREATE TABLE support_ticket_events (
    id             BIGSERIAL PRIMARY KEY,
    ticket_id      UUID NOT NULL REFERENCES support_tickets (id),
    action         VARCHAR(255) NOT NULL,
    actor          VARCHAR(160) NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_support_ticket_events_ticket ON support_ticket_events (ticket_id, id);

CREATE TABLE booking_interventions (
    id                BIGSERIAL PRIMARY KEY,
    booking_id        UUID NOT NULL REFERENCES bookings (id),
    intervention_type VARCHAR(64) NOT NULL,
    note              TEXT NOT NULL,
    performed_by      VARCHAR(160) NOT NULL,
    created_at        TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_booking_interventions_booking ON booking_interventions (booking_id, id);
