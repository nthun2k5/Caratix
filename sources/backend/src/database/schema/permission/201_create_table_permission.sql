-- Bảng permissions
CREATE TABLE IF NOT EXISTS permission.permissions (id uuid PRIMARY KEY DEFAULT common.gen_random_uuid());

ALTER TABLE permission.permissions 
    ADD COLUMN IF NOT EXISTS parent_id uuid REFERENCES permission.permissions(id) ON DELETE CASCADE,
    ADD COLUMN IF NOT EXISTS type varchar(20) DEFAULT 'ACTION',
    ADD COLUMN IF NOT EXISTS name varchar(100) UNIQUE,
    ADD COLUMN IF NOT EXISTS label varchar(255),
    ADD COLUMN IF NOT EXISTS route varchar(255),
    ADD COLUMN IF NOT EXISTS sort_order integer DEFAULT 0,
    ADD COLUMN IF NOT EXISTS is_active boolean DEFAULT true,
    ADD COLUMN IF NOT EXISTS created_at timestamp DEFAULT now(),
    ADD COLUMN IF NOT EXISTS updated_at timestamp DEFAULT now();

-- Bảng roles
CREATE TABLE IF NOT EXISTS permission.roles (id uuid PRIMARY KEY DEFAULT common.gen_random_uuid());

ALTER TABLE permission.roles 
    ADD COLUMN IF NOT EXISTS name varchar(100),
    ADD COLUMN IF NOT EXISTS slug varchar(100) UNIQUE,
    ADD COLUMN IF NOT EXISTS description text,
    ADD COLUMN IF NOT EXISTS is_default boolean DEFAULT false,
    ADD COLUMN IF NOT EXISTS is_active boolean DEFAULT true,
    ADD COLUMN IF NOT EXISTS created_at timestamp DEFAULT now(),
    ADD COLUMN IF NOT EXISTS updated_at timestamp DEFAULT now();

-- Bảng trung gian role_permissions
CREATE TABLE IF NOT EXISTS permission.role_permissions (
    role_id uuid REFERENCES permission.roles(id) ON DELETE CASCADE,
    permission_id uuid REFERENCES permission.permissions(id) ON DELETE CASCADE,
    created_at timestamp DEFAULT now(),
    PRIMARY KEY (role_id, permission_id)
);

-- Bảng trung gian user_roles
CREATE TABLE IF NOT EXISTS permission.user_roles (
    user_id uuid REFERENCES users.users(id) ON DELETE CASCADE,
    role_id uuid REFERENCES permission.roles(id) ON DELETE CASCADE,
    created_at timestamp DEFAULT now(),
    PRIMARY KEY (user_id, role_id)
);
