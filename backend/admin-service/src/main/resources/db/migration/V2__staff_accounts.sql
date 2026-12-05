ALTER TABLE admin_users
    ADD COLUMN workspace     VARCHAR(40) NOT NULL DEFAULT 'super_admin',
    ADD COLUMN status        VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    ADD COLUMN created_by    UUID REFERENCES admin_users (id),
    ADD COLUMN last_login_at TIMESTAMPTZ,
    ADD CONSTRAINT chk_admin_users_workspace CHECK (workspace IN (
        'super_admin', 'help_support', 'booking_manager', 'verification_exec',
        'refund_manager', 'technical_manager', 'crm', 'operations_manager')),
    ADD CONSTRAINT chk_admin_users_status CHECK (status IN ('ACTIVE', 'INACTIVE'));

CREATE INDEX idx_admin_users_workspace_status ON admin_users (workspace, status);
