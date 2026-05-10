-- Hàm sinh mã định danh (ID) chuẩn hóa
CREATE OR REPLACE FUNCTION common.fn_generate_id(p_tag TEXT)
RETURNS TEXT AS $$
BEGIN
    RETURN UPPER(p_tag) || '-' || TO_CHAR(CURRENT_DATE, 'YYMMDD') || '-' || UPPER(SUBSTR(MD5(gen_random_uuid()::TEXT), 1, 6));
END;
$$ LANGUAGE plpgsql;
