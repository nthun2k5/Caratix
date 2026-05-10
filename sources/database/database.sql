
-- ======================================================
-- ==================== CREATE DATABASE ===================
-- ======================================================

CREATE DATABASE IF NOT EXISTS Orinox;

-- ======================================================
-- ==================== CREATE SCHEMA ===================
-- ======================================================

-- Tạo các schema cần thiết
DO $$ 
BEGIN 
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'common') THEN CREATE SCHEMA common; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'account') THEN CREATE SCHEMA account; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'auth') THEN CREATE SCHEMA auth; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'permission') THEN CREATE SCHEMA permission; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'document') THEN CREATE SCHEMA document; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'system') THEN CREATE SCHEMA system; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'category') THEN CREATE SCHEMA category; END IF;
END $$;

-- ======================================================
-- ==================== CREATE EXTENSION ===================
-- ======================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA common;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA common;

-- ======================================================
-- ==================== CREATE FUNCTION ===================
-- ======================================================

-- Hàm sinh mã định danh (ID) chuẩn hóa
CREATE OR REPLACE FUNCTION common.fn_generate_id(p_tag TEXT)
RETURNS TEXT AS $$
BEGIN
    RETURN UPPER(p_tag) || '-' || TO_CHAR(CURRENT_DATE, 'YYMMDD') || '-' || UPPER(SUBSTR(MD5(gen_random_uuid()::TEXT), 1, 6));
END;
$$ LANGUAGE plpgsql;

-- ======================================================
-- ==================== CREATE TABLE ====================
-- ======================================================

-- table account
CREATE TABLE IF NOT EXISTS account.account (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id VARCHAR(20) DEFAULT common.fn_generate_id('ACC'),

    username VARCHAR(255) NOT NULL UNIQUE,
    password TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- table account_information
CREATE TABLE IF NOT EXISTS account.account_information (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_information_id VARCHAR(50) DEFAULT common.fn_generate_id('ACC_INFO'),
    
    name VARCHAR(255) NOT NULL,
    phone VARCHAR(20),
    email VARCHAR(100),
    
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);