-- Dọn dẹp public
DROP SCHEMA IF EXISTS public CASCADE;
CREATE SCHEMA public;

-- Khởi tạo các phân vùng schema
DO $$ 
BEGIN 
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'common') THEN CREATE SCHEMA common; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'users') THEN CREATE SCHEMA users; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'permission') THEN CREATE SCHEMA permission; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'auth') THEN CREATE SCHEMA auth; END IF;
END $$;

-- Cài đặt extension
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA common;
