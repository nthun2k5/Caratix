-- ============================================================
--  CLIENT DB — Máy khách hàng tự quản lý
--  Toàn bộ nghiệp vụ cửa hàng trang sức
--  PostgreSQL
-- ============================================================

-- ==================== CREATE SCHEMA ====================
DO $$ 
BEGIN 
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'config') THEN CREATE SCHEMA common; END IF;
END $$;

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- ============================================================
--  SCHEMA 1: CONFIG — Cấu hình & License
-- ============================================================

CREATE TABLE config.system (
    id                      UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    store_name              VARCHAR(200) NOT NULL,
    store_address           TEXT,
    store_phone             VARCHAR(20),
    store_email             VARCHAR(150),
    tax_code                VARCHAR(20),
    currency                VARCHAR(10)  NOT NULL DEFAULT 'VND',
    timezone                VARCHAR(50)  NOT NULL DEFAULT 'Asia/Ho_Chi_Minh',
    logo_path               TEXT,
    invoice_footer          TEXT,
    -- License info (sync từ Vendor DB)
    license_key             VARCHAR(64)  NOT NULL,
    machine_id              VARCHAR(128) NOT NULL,
    license_verified_at     TIMESTAMPTZ,
    license_expired_at      DATE,
    app_version             VARCHAR(20),
    -- Chỉ có 1 dòng duy nhất
    CONSTRAINT single_row CHECK (id IS NOT NULL)
);

CREATE TABLE feature_flags (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    feature_key     VARCHAR(100) NOT NULL UNIQUE,  -- vd: accounting, vat_invoice, multi_store
    is_enabled      BOOLEAN     NOT NULL DEFAULT TRUE,
    synced_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Seed mặc định toàn bộ tính năng bật
INSERT INTO feature_flags (feature_key, is_enabled) VALUES
    ('pos_sales',           TRUE),
    ('inventory',           TRUE),
    ('customers',           TRUE),
    ('accounting',          TRUE),
    ('vat_invoice',         TRUE),
    ('purchase_orders',     TRUE),
    ('reports',             TRUE),
    ('gold_price',          TRUE);

-- ============================================================
--  SCHEMA 2: AUTH — Người dùng & Phân quyền
-- ============================================================

CREATE TABLE users (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name       VARCHAR(200) NOT NULL,
    email           VARCHAR(150) NOT NULL UNIQUE,
    password_hash   VARCHAR(255) NOT NULL,
    role            VARCHAR(20)  NOT NULL DEFAULT 'staff'
                        CHECK (role IN ('owner', 'staff')),
    is_active       BOOLEAN     NOT NULL DEFAULT TRUE,
    last_login_at   TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 1. Permissions (Hierarchical tree structure)
CREATE TABLE permissions (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    parent_id       UUID        REFERENCES permissions(id) ON DELETE CASCADE,
    permission_key  VARCHAR(100) NOT NULL UNIQUE,  -- e.g., 'sales.create', 'inventory.view'
    name            VARCHAR(200) NOT NULL,
    description     TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Roles (Standard role definition)
CREATE TABLE roles (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    name            VARCHAR(100) NOT NULL UNIQUE,  -- e.g., 'Quản trị', 'Thu ngân', 'Kho'
    description     TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Role-based Permission mapping
CREATE TABLE role_permissions (
    role_id         UUID        NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    permission_id   UUID        NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
    PRIMARY KEY (role_id, permission_id)
);

-- 4. User-Role mapping (A user can have multiple roles)
CREATE TABLE user_roles (
    user_id         UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role_id         UUID        NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    PRIMARY KEY (user_id, role_id)
);

-- 5. User-based Permission mapping (Direct assignment)
CREATE TABLE user_permissions (
    user_id         UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    permission_id   UUID        NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
    PRIMARY KEY (user_id, permission_id)
);

-- Seed basic hierarchical permissions
DO $$
DECLARE
    v_root_id UUID;
    v_feat RECORD;
BEGIN
    FOR v_feat IN (SELECT feature_key FROM feature_flags) LOOP
        -- Create Parent Permission
        INSERT INTO permissions (permission_key, name)
        VALUES (v_feat.feature_key, 'Quản lý ' || v_feat.feature_key)
        RETURNING id INTO v_root_id;

        -- Create Sub-permissions
        INSERT INTO permissions (parent_id, permission_key, name) VALUES
            (v_root_id, v_feat.feature_key || '.view',   'Xem ' || v_feat.feature_key),
            (v_root_id, v_feat.feature_key || '.create', 'Thêm mới ' || v_feat.feature_key),
            (v_root_id, v_feat.feature_key || '.edit',   'Sửa ' || v_feat.feature_key),
            (v_root_id, v_feat.feature_key || '.delete', 'Xóa ' || v_feat.feature_key);
    END LOOP;
END $$;

-- ============================================================
--  SCHEMA 3: CATALOG — Danh mục & Sản phẩm
-- ============================================================

CREATE TABLE product_categories (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    name            VARCHAR(200) NOT NULL,
    parent_id       UUID        REFERENCES product_categories(id),  -- danh mục cha
    sort_order      SMALLINT    NOT NULL DEFAULT 0,
    is_active       BOOLEAN     NOT NULL DEFAULT TRUE
);

CREATE TABLE suppliers (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    name            VARCHAR(200) NOT NULL,
    phone           VARCHAR(20),
    email           VARCHAR(150),
    tax_code        VARCHAR(20),
    address         TEXT,
    contact_person  VARCHAR(200),
    notes           TEXT,
    is_active       BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE products (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    category_id     UUID        REFERENCES product_categories(id),
    sku             VARCHAR(50) NOT NULL UNIQUE,
    name            VARCHAR(300) NOT NULL,
    material        VARCHAR(50),                   -- vàng, bạc, bạch kim, đá
    karat           VARCHAR(10),                   -- 9k, 10k, 14k, 18k, 24k
    weight_gram     NUMERIC(10,3),                 -- trọng lượng gram
    labor_cost      NUMERIC(15,0) NOT NULL DEFAULT 0,  -- tiền công
    selling_price   NUMERIC(15,0) NOT NULL DEFAULT 0,
    barcode         VARCHAR(100),
    image_path      TEXT,
    notes           TEXT,
    is_active       BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE gold_prices (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    karat           VARCHAR(10) NOT NULL,          -- 9k, 10k, 14k, 18k, 24k
    buy_price       NUMERIC(15,0) NOT NULL,        -- giá mua vào (VND/chỉ)
    sell_price      NUMERIC(15,0) NOT NULL,        -- giá bán ra
    effective_date  DATE        NOT NULL DEFAULT CURRENT_DATE,
    source          VARCHAR(100),                  -- SJC, PNJ, DOJI...
    created_by      UUID        REFERENCES users(id),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
--  SCHEMA 4: INVENTORY — Tồn kho
-- ============================================================

CREATE TABLE inventory (
    id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id          UUID        NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    quantity_on_hand    INT         NOT NULL DEFAULT 0,
    quantity_reserved   INT         NOT NULL DEFAULT 0,  -- đang trong đơn chưa xuất
    reorder_point       INT         NOT NULL DEFAULT 0,  -- mức cảnh báo hết hàng
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (product_id)
);

CREATE TABLE purchase_orders (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    po_code         VARCHAR(50) NOT NULL UNIQUE,
    supplier_id     UUID        REFERENCES suppliers(id),
    user_id         UUID        REFERENCES users(id),
    order_date      DATE        NOT NULL DEFAULT CURRENT_DATE,
    total_amount    NUMERIC(15,0) NOT NULL DEFAULT 0,
    status          VARCHAR(20) NOT NULL DEFAULT 'pending'
                        CHECK (status IN ('pending', 'received', 'cancelled')),
    notes           TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE purchase_order_items (
    id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    purchase_order_id   UUID        NOT NULL REFERENCES purchase_orders(id) ON DELETE CASCADE,
    product_id          UUID        NOT NULL REFERENCES products(id),
    quantity            INT         NOT NULL DEFAULT 1,
    unit_cost           NUMERIC(15,0) NOT NULL DEFAULT 0,
    subtotal            NUMERIC(15,0) GENERATED ALWAYS AS (quantity * unit_cost) STORED
);

CREATE TABLE stock_adjustments (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id      UUID        NOT NULL REFERENCES products(id),
    user_id         UUID        REFERENCES users(id),
    quantity_before INT         NOT NULL,
    quantity_after  INT         NOT NULL,
    reason          VARCHAR(200),
    adjusted_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
--  SCHEMA 5: SALES — Bán hàng & Khách hàng
-- ============================================================

CREATE TABLE customer_groups (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    name            VARCHAR(100) NOT NULL UNIQUE,  -- Thường, VIP, Sỉ...
    discount_rate   NUMERIC(5,2) NOT NULL DEFAULT 0  -- % giảm giá mặc định
);

CREATE TABLE customers (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name       VARCHAR(200) NOT NULL,
    phone           VARCHAR(20)  NOT NULL UNIQUE,
    email           VARCHAR(150),
    address         TEXT,
    birthday        DATE,
    gender          VARCHAR(10)  CHECK (gender IN ('male', 'female', 'other')),
    group_id        UUID        REFERENCES customer_groups(id),
    loyalty_points  INT         NOT NULL DEFAULT 0,
    notes           TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE orders (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    order_code      VARCHAR(50) NOT NULL UNIQUE,
    customer_id     UUID        REFERENCES customers(id),
    user_id         UUID        REFERENCES users(id),   -- nhân viên bán
    order_date      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    subtotal        NUMERIC(15,0) NOT NULL DEFAULT 0,
    discount_amount NUMERIC(15,0) NOT NULL DEFAULT 0,
    total_amount    NUMERIC(15,0) NOT NULL DEFAULT 0,
    paid_amount     NUMERIC(15,0) NOT NULL DEFAULT 0,
    change_amount   NUMERIC(15,0) NOT NULL DEFAULT 0,
    status          VARCHAR(20) NOT NULL DEFAULT 'completed'
                        CHECK (status IN ('draft', 'completed', 'cancelled', 'refunded')),
    notes           TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE order_items (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id        UUID        NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    product_id      UUID        NOT NULL REFERENCES products(id),
    gold_price_id   UUID        REFERENCES gold_prices(id),  -- giá vàng tại thời điểm bán
    quantity        INT         NOT NULL DEFAULT 1,
    unit_price      NUMERIC(15,0) NOT NULL,        -- giá tại thời điểm bán, không đổi sau
    discount_item   NUMERIC(15,0) NOT NULL DEFAULT 0,
    subtotal        NUMERIC(15,0) NOT NULL
);

CREATE TABLE payments (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id        UUID        NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    method          VARCHAR(20) NOT NULL
                        CHECK (method IN ('cash', 'card', 'qr', 'transfer', 'installment')),
    amount_paid     NUMERIC(15,0) NOT NULL,
    reference_code  VARCHAR(100),                  -- mã giao dịch thẻ/QR
    paid_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    status          VARCHAR(20) NOT NULL DEFAULT 'paid'
                        CHECK (status IN ('paid', 'refunded'))
);

CREATE TABLE returns (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    return_code     VARCHAR(50) NOT NULL UNIQUE,
    original_order_id UUID      REFERENCES orders(id),
    customer_id     UUID        REFERENCES customers(id),
    user_id         UUID        REFERENCES users(id),
    return_date     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    total_refund    NUMERIC(15,0) NOT NULL DEFAULT 0,
    reason          TEXT,
    status          VARCHAR(20) NOT NULL DEFAULT 'completed'
                        CHECK (status IN ('completed', 'cancelled'))
);

-- ============================================================
--  SCHEMA 6: ACCOUNTING — Kế toán chuẩn VN
-- ============================================================

CREATE TABLE fiscal_periods (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    name            VARCHAR(50) NOT NULL,          -- vd: Tháng 1/2025, Q1/2025
    period_type     VARCHAR(10) NOT NULL CHECK (period_type IN ('month', 'quarter', 'year')),
    start_date      DATE        NOT NULL,
    end_date        DATE        NOT NULL,
    is_closed       BOOLEAN     NOT NULL DEFAULT FALSE,
    closed_at       TIMESTAMPTZ,
    closed_by       UUID        REFERENCES users(id)
);

CREATE TABLE chart_of_accounts (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    account_code    VARCHAR(10) NOT NULL UNIQUE,   -- TK 111, 131, 511...
    account_name    VARCHAR(200) NOT NULL,
    account_type    VARCHAR(20) NOT NULL
                        CHECK (account_type IN ('asset', 'liability', 'equity', 'revenue', 'expense')),
    normal_balance  VARCHAR(10) NOT NULL
                        CHECK (normal_balance IN ('debit', 'credit')),
    parent_id       UUID        REFERENCES chart_of_accounts(id),
    is_system       BOOLEAN     NOT NULL DEFAULT TRUE,  -- hệ thống không cho xóa
    is_active       BOOLEAN     NOT NULL DEFAULT TRUE
);

-- Seed tài khoản kế toán chuẩn VN cơ bản
INSERT INTO chart_of_accounts (account_code, account_name, account_type, normal_balance, is_system) VALUES
    ('111',  'Tiền mặt',                        'asset',     'debit',  TRUE),
    ('112',  'Tiền gửi ngân hàng',              'asset',     'debit',  TRUE),
    ('131',  'Phải thu khách hàng',             'asset',     'debit',  TRUE),
    ('156',  'Hàng hóa',                        'asset',     'debit',  TRUE),
    ('211',  'Tài sản cố định',                 'asset',     'debit',  TRUE),
    ('331',  'Phải trả nhà cung cấp',           'liability', 'credit', TRUE),
    ('333',  'Thuế và các khoản phải nộp NN',   'liability', 'credit', TRUE),
    ('411',  'Vốn đầu tư chủ sở hữu',          'equity',    'credit', TRUE),
    ('511',  'Doanh thu bán hàng',              'revenue',   'credit', TRUE),
    ('521',  'Các khoản giảm trừ doanh thu',    'revenue',   'debit',  TRUE),
    ('632',  'Giá vốn hàng bán',               'expense',   'debit',  TRUE),
    ('641',  'Chi phí bán hàng',               'expense',   'debit',  TRUE),
    ('642',  'Chi phí quản lý doanh nghiệp',   'expense',   'debit',  TRUE);

CREATE TABLE journal_entries (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    entry_code      VARCHAR(50) NOT NULL UNIQUE,
    entry_date      DATE        NOT NULL DEFAULT CURRENT_DATE,
    fiscal_period_id UUID       REFERENCES fiscal_periods(id),
    reference_type  VARCHAR(30),                   -- order, purchase_order, adjustment...
    reference_id    UUID,                          -- ID của chứng từ gốc
    description     TEXT        NOT NULL,
    created_by      UUID        REFERENCES users(id),
    is_posted       BOOLEAN     NOT NULL DEFAULT FALSE,
    posted_at       TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE journal_entry_lines (
    id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    journal_entry_id    UUID        NOT NULL REFERENCES journal_entries(id) ON DELETE CASCADE,
    account_id          UUID        NOT NULL REFERENCES chart_of_accounts(id),
    debit_amount        NUMERIC(15,0) NOT NULL DEFAULT 0,
    credit_amount       NUMERIC(15,0) NOT NULL DEFAULT 0,
    description         TEXT,
    CONSTRAINT debit_or_credit CHECK (
        (debit_amount > 0 AND credit_amount = 0) OR
        (credit_amount > 0 AND debit_amount = 0)
    )
);

CREATE TABLE tax_invoices (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    invoice_number  VARCHAR(50) NOT NULL UNIQUE,
    order_id        UUID        REFERENCES orders(id),
    invoice_date    DATE        NOT NULL DEFAULT CURRENT_DATE,
    tax_rate        NUMERIC(5,2) NOT NULL DEFAULT 10, -- % VAT: 0, 5, 10
    subtotal        NUMERIC(15,0) NOT NULL DEFAULT 0,
    tax_amount      NUMERIC(15,0) NOT NULL DEFAULT 0,
    total_with_tax  NUMERIC(15,0) NOT NULL DEFAULT 0,
    buyer_name      VARCHAR(200),
    buyer_tax_code  VARCHAR(20),
    buyer_address   TEXT,
    status          VARCHAR(20) NOT NULL DEFAULT 'issued'
                        CHECK (status IN ('issued', 'cancelled')),
    created_by      UUID        REFERENCES users(id),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
--  INDEXES
-- ============================================================

-- Auth
CREATE INDEX idx_users_email           ON users (email);
CREATE INDEX idx_users_role            ON users (role);
CREATE INDEX idx_permissions_parent    ON permissions (parent_id);
CREATE INDEX idx_roles_name            ON roles (name);
CREATE INDEX idx_user_roles_uid        ON user_roles (user_id);
CREATE INDEX idx_user_roles_rid        ON user_roles (role_id);

-- Products
CREATE INDEX idx_products_sku          ON products (sku);
CREATE INDEX idx_products_barcode      ON products (barcode);
CREATE INDEX idx_products_category     ON products (category_id);
CREATE INDEX idx_products_name_trgm    ON products USING gin (name gin_trgm_ops);

-- Inventory
CREATE INDEX idx_inventory_product     ON inventory (product_id);

-- Sales
CREATE INDEX idx_customers_phone       ON customers (phone);
CREATE INDEX idx_customers_name_trgm   ON customers USING gin (full_name gin_trgm_ops);
CREATE INDEX idx_orders_code           ON orders (order_code);
CREATE INDEX idx_orders_date           ON orders (order_date);
CREATE INDEX idx_orders_customer       ON orders (customer_id);
CREATE INDEX idx_order_items_order     ON order_items (order_id);
CREATE INDEX idx_payments_order        ON payments (order_id);

-- Gold prices
CREATE INDEX idx_gold_prices_date      ON gold_prices (effective_date DESC);

-- Accounting
CREATE INDEX idx_journal_date          ON journal_entries (entry_date);
CREATE INDEX idx_journal_ref           ON journal_entries (reference_type, reference_id);
CREATE INDEX idx_jel_entry             ON journal_entry_lines (journal_entry_id);
CREATE INDEX idx_jel_account           ON journal_entry_lines (account_id);
CREATE INDEX idx_tax_invoices_order    ON tax_invoices (order_id);

-- ============================================================
--  TRIGGER: tự động cập nhật updated_at
-- ============================================================

CREATE OR REPLACE FUNCTION trigger_set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER set_updated_at_products
    BEFORE UPDATE ON products
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER set_updated_at_inventory
    BEFORE UPDATE ON inventory
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

-- ============================================================
--  TRIGGER: tự động tạo bản ghi inventory khi thêm sản phẩm
-- ============================================================

CREATE OR REPLACE FUNCTION trigger_create_inventory()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO inventory (product_id, quantity_on_hand)
    VALUES (NEW.id, 0)
    ON CONFLICT (product_id) DO NOTHING;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER auto_create_inventory
    AFTER INSERT ON products
    FOR EACH ROW EXECUTE FUNCTION trigger_create_inventory();
