-- ==================== CREATE SCHEMA ====================
DO $$ 
BEGIN 
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'common') THEN CREATE SCHEMA common; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'users') THEN CREATE SCHEMA users; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'permission') THEN CREATE SCHEMA permission; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'auth') THEN CREATE SCHEMA auth; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'document') THEN CREATE SCHEMA document; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'system') THEN CREATE SCHEMA system; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'category') THEN CREATE SCHEMA category; END IF;
END $$;