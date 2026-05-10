-- ============================================================
--  VENDOR DB — Server của bạn
--  Chỉ quản lý license, không chứa data khách hàng
--  PostgreSQL
-- ============================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ------------------------------------------------------------
--  1. licenses
-- ------------------------------------------------------------
CREATE TABLE licenses (
    id              UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    license_key     VARCHAR(64)     NOT NULL UNIQUE,
    customer_name   VARCHAR(200)    NOT NULL,
    customer_phone  VARCHAR(20),
    customer_email  VARCHAR(150),
    max_machines    SMALLINT        NOT NULL DEFAULT 1,
    issued_at       DATE            NOT NULL DEFAULT CURRENT_DATE,
    expired_at      DATE,                          -- NULL = vĩnh viễn
    status          VARCHAR(20)     NOT NULL DEFAULT 'active'
                        CHECK (status IN ('active', 'revoked', 'expired')),
    notes           TEXT,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

-- ------------------------------------------------------------
--  2. license_activations
-- ------------------------------------------------------------
CREATE TABLE license_activations (
    id              UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    license_id      UUID            NOT NULL REFERENCES licenses(id) ON DELETE CASCADE,
    machine_id      VARCHAR(128)    NOT NULL,      -- hash của hardware info
    machine_name    VARCHAR(200),                  -- tên máy tính
    ip_address      VARCHAR(45),
    activated_at    TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    last_ping_at    TIMESTAMPTZ,
    status          VARCHAR(20)     NOT NULL DEFAULT 'active'
                        CHECK (status IN ('active', 'deactivated')),
    UNIQUE (license_id, machine_id)
);

-- ------------------------------------------------------------
--  3. software_versions
-- ------------------------------------------------------------
CREATE TABLE software_versions (
    id              UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    version_no      VARCHAR(20)     NOT NULL UNIQUE,  -- vd: 1.0.0, 1.2.3
    release_date    DATE            NOT NULL DEFAULT CURRENT_DATE,
    download_url    TEXT,
    release_notes   TEXT,
    is_latest       BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

-- Đảm bảo chỉ có 1 version là latest
CREATE UNIQUE INDEX idx_one_latest_version
    ON software_versions (is_latest)
    WHERE is_latest = TRUE;

-- ------------------------------------------------------------
--  INDEXES
-- ------------------------------------------------------------
CREATE INDEX idx_licenses_key        ON licenses (license_key);
CREATE INDEX idx_licenses_status     ON licenses (status);
CREATE INDEX idx_activations_license ON license_activations (license_id);
CREATE INDEX idx_activations_machine ON license_activations (machine_id);

-- ------------------------------------------------------------
--  HÀM TIỆN ÍCH: tạo license key ngẫu nhiên
--  Format: XXXX-XXXX-XXXX-XXXX (uppercase alphanumeric)
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION generate_license_key()
RETURNS VARCHAR AS $$
DECLARE
    chars TEXT := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    key   TEXT := '';
    i     INT;
BEGIN
    FOR i IN 1..16 LOOP
        key := key || substr(chars, floor(random() * length(chars) + 1)::INT, 1);
        IF i IN (4, 8, 12) THEN
            key := key || '-';
        END IF;
    END LOOP;
    RETURN key;
END;
$$ LANGUAGE plpgsql;

-- ------------------------------------------------------------
--  HÀM KIỂM TRA: license còn hợp lệ không
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION check_license(p_key VARCHAR, p_machine_id VARCHAR)
RETURNS JSONB AS $$
DECLARE
    lic         licenses%ROWTYPE;
    act_count   INT;
    result      JSONB;
BEGIN
    -- Tìm license
    SELECT * INTO lic FROM licenses WHERE license_key = p_key;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('valid', false, 'reason', 'key_not_found');
    END IF;

    IF lic.status = 'revoked' THEN
        RETURN jsonb_build_object('valid', false, 'reason', 'key_revoked');
    END IF;

    IF lic.expired_at IS NOT NULL AND lic.expired_at < CURRENT_DATE THEN
        UPDATE licenses SET status = 'expired' WHERE id = lic.id;
        RETURN jsonb_build_object('valid', false, 'reason', 'key_expired');
    END IF;

    -- Kiểm tra máy này đã được kích hoạt chưa
    IF EXISTS (
        SELECT 1 FROM license_activations
        WHERE license_id = lic.id AND machine_id = p_machine_id AND status = 'active'
    ) THEN
        -- Máy đã kích hoạt → update ping
        UPDATE license_activations
        SET last_ping_at = NOW()
        WHERE license_id = lic.id AND machine_id = p_machine_id;

        RETURN jsonb_build_object(
            'valid',        true,
            'reason',       'already_activated',
            'expired_at',   lic.expired_at,
            'customer',     lic.customer_name
        );
    END IF;

    -- Kiểm tra còn slot máy không
    SELECT COUNT(*) INTO act_count
    FROM license_activations
    WHERE license_id = lic.id AND status = 'active';

    IF act_count >= lic.max_machines THEN
        RETURN jsonb_build_object('valid', false, 'reason', 'max_machines_reached');
    END IF;

    -- Kích hoạt máy mới
    INSERT INTO license_activations (license_id, machine_id, activated_at, last_ping_at)
    VALUES (lic.id, p_machine_id, NOW(), NOW());

    RETURN jsonb_build_object(
        'valid',        true,
        'reason',       'newly_activated',
        'expired_at',   lic.expired_at,
        'customer',     lic.customer_name
    );
END;
$$ LANGUAGE plpgsql;
