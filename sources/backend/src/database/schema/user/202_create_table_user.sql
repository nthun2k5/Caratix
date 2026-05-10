CREATE TABLE IF NOT EXISTS users.users (id uuid PRIMARY KEY DEFAULT common.gen_random_uuid());

ALTER TABLE users.users 
    ADD COLUMN IF NOT EXISTS email varchar(255) UNIQUE,
    ADD COLUMN IF NOT EXISTS password varchar(255),
    ADD COLUMN IF NOT EXISTS created_at timestamp DEFAULT now(),
    ADD COLUMN IF NOT EXISTS updated_at timestamp DEFAULT now();
