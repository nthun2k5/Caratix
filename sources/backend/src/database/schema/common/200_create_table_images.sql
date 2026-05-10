CREATE TABLE IF NOT EXISTS common.images (id uuid PRIMARY KEY DEFAULT common.gen_random_uuid());

ALTER TABLE common.images 
    ADD COLUMN IF NOT EXISTS image_id varchar(50) DEFAULT common.fn_generate_id('IMG'),
    ADD COLUMN IF NOT EXISTS path varchar(1000),
    ADD COLUMN IF NOT EXISTS created_at timestamp DEFAULT now(),
    ADD COLUMN IF NOT EXISTS updated_at timestamp DEFAULT now();
