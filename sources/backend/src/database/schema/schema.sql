CREATE DATABASE IF NOT EXISTS Orinox;,

-- ==================== CREATE SCHEMA ====================
DO $$ 
BEGIN 
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'common') THEN CREATE SCHEMA common; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'users') THEN CREATE SCHEMA users; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'permission') THEN CREATE SCHEMA permission; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'auth') THEN CREATE SCHEMA auth; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'document') THEN CREATE SCHEMA document; END IF;
END $$;
O

-- ==================== CREATE EXTENSION ====================
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA common;

-- ==================== CREATE FUNCTION ====================
CREATE OR REPLACE FUNCTION common.fn_generate_id(p_tag TEXT)
RETURNS TEXT AS $$
BEGIN
    RETURN UPPER(p_tag) || '-' || TO_CHAR(CURRENT_DATE, 'YYMMDD') || '-' || UPPER(SUBSTR(MD5(gen_random_uuid()::TEXT), 1, 6));
END;
$$ LANGUAGE plpgsql;

-- ==================== CREATE TABLE ====================

-- Table: common.images
CREATE TABLE IF NOT EXISTS common.images (
    id VARCHAR(50) PRIMARY KEY DEFAULT common.fn_generate_id('IMG'),
    data_base64 TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Table: permission.permissions
CREATE TABLE IF NOT EXISTS permission.permissions (
    id VARCHAR(50) PRIMARY KEY DEFAULT common.fn_generate_id('PERMISSION'),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Table: permission.roles
CREATE TABLE IF NOT EXISTS permission.roles (
    id VARCHAR(50) PRIMARY KEY DEFAULT common.fn_generate_id('ROLE'),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Table: permission.role_permissions
CREATE TABLE IF NOT EXISTS permission.role_permissions (
    id VARCHAR(50) PRIMARY KEY DEFAULT common.fn_generate_id('ROLE_PERMISSION'),
    role_id VARCHAR(50) NOT NULL REFERENCES permission.roles(id),
    permission_id VARCHAR(50) NOT NULL REFERENCES permission.permissions(id),
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Table: document.units
CREATE TABLE IF NOT EXISTS document.units (
    id VARCHAR(50) PRIMARY KEY DEFAULT common.fn_generate_id('UNIT'),
    name VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);