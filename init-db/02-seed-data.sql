-- Seed Data Script
-- Additional test/development data for local development

-- Example: Add more test users
INSERT INTO users (username, email)
VALUES
    ('developer', 'dev@localhost.com'),
    ('testuser2', 'test2@localhost.com'),
    ('testuser3', 'test3@localhost.com')
ON CONFLICT (username) DO NOTHING;

-- Add your custom seed data below
-- This is useful for development and testing environments

DO $$
BEGIN
    RAISE NOTICE 'Seed data loaded successfully';
END $$;
