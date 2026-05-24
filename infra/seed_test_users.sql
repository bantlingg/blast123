-- Seed test users for development/testing
-- Password for ALL users: Admin123!
-- Run: psql "postgres://blast:blast_secret@localhost:5432/blastdb" -f infra/seed_test_users.sql

-- 1. Create test organization
INSERT INTO organizations (id, name)
VALUES ('10000000-0000-0000-0000-000000000001', 'Test Mine Corp')
ON CONFLICT (id) DO NOTHING;

-- 2. Create users (bcrypt hash of "Admin123!")
INSERT INTO users (id, organization_id, email, password_hash, role_id, is_active)
VALUES
    -- Admin
    (
        '20000000-0000-0000-0000-000000000001',
        '10000000-0000-0000-0000-000000000001',
        'admin@blast.local',
        '$2b$10$EUYP.6vNmLu8r4iAYAaoneIfxO9v7mOH2rwTqjDNu.qWw.N5Pyy.a',
        '00000000-0000-0000-0000-000000000001',  -- admin role
        true
    ),
    -- Blasting Engineer
    (
        '20000000-0000-0000-0000-000000000002',
        '10000000-0000-0000-0000-000000000001',
        'engineer@blast.local',
        '$2b$10$EUYP.6vNmLu8r4iAYAaoneIfxO9v7mOH2rwTqjDNu.qWw.N5Pyy.a',
        '00000000-0000-0000-0000-000000000002',  -- blasting_engineer role
        true
    ),
    -- Mine Surveyor
    (
        '20000000-0000-0000-0000-000000000003',
        '10000000-0000-0000-0000-000000000001',
        'surveyor@blast.local',
        '$2b$10$EUYP.6vNmLu8r4iAYAaoneIfxO9v7mOH2rwTqjDNu.qWw.N5Pyy.a',
        '00000000-0000-0000-0000-000000000003',  -- mine_surveyor role
        true
    )
ON CONFLICT (email) DO NOTHING;

-- 3. Create a test mine
INSERT INTO mines (id, organization_id, name, location)
VALUES (
    '30000000-0000-0000-0000-000000000001',
    '10000000-0000-0000-0000-000000000001',
    'North Quarry',
    ST_SetSRID(ST_MakePoint(-0.1278, 51.5074), 4326)
)
ON CONFLICT (id) DO NOTHING;

-- 4. Create a test blast site
INSERT INTO blast_sites (id, mine_id, name)
VALUES (
    '40000000-0000-0000-0000-000000000001',
    '30000000-0000-0000-0000-000000000001',
    'Site A — Level 3'
)
ON CONFLICT (id) DO NOTHING;

-- Done
SELECT 'Users created:' AS status;
SELECT email, (SELECT name FROM roles WHERE id = role_id) AS role FROM users;
