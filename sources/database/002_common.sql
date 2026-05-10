-- ======================================================
-- ================== CREATE FUNCTION ===================
-- ======================================================

CREATE OR REPLACE FUNCTION common.fn_generate_id(p_tag TEXT)
RETURNS TEXT AS $$
BEGIN
    RETURN UPPER(p_tag) || '-' || TO_CHAR(CURRENT_DATE, 'YYMMDD') || '-' || UPPER(SUBSTR(MD5(gen_random_uuid()::TEXT), 1, 6));
END;
$$ LANGUAGE plpgsql;

-- ======================================================
-- ==================== CREATE TABLE ====================
-- ======================================================

-- Table: common.images
CREATE TABLE IF NOT EXISTS common.images (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    image_id VARCHAR(50) DEFAULT common.fn_generate_id('IMG'),
    
    fk_account_id VARCHAR(20) REFERENCES auth.account(account_id) ON DELETE CASCADE,

    file_path TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT NOW()
);