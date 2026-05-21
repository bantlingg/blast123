-- +goose Up
INSERT INTO roles (id, name) VALUES
    ('00000000-0000-0000-0000-000000000001', 'admin'),
    ('00000000-0000-0000-0000-000000000002', 'blasting_engineer'),
    ('00000000-0000-0000-0000-000000000003', 'mine_surveyor');

INSERT INTO permissions (name) VALUES
    ('users.create'),
    ('users.update'),
    ('users.delete'),
    ('roles.assign'),
    ('mines.create'),
    ('blast_sites.create'),
    ('blast_sites.members.add'),
    ('blast_passports.create'),
    ('blast_passports.update'),
    ('media_assets.upload'),
    ('reports.view'),
    ('reports.export'),
    ('reports.update'),
    ('recommendations.view');

-- admin gets all permissions
INSERT INTO role_permissions (role_id, permission_id)
SELECT '00000000-0000-0000-0000-000000000001', id FROM permissions;

-- blasting_engineer
INSERT INTO role_permissions (role_id, permission_id)
SELECT '00000000-0000-0000-0000-000000000002', id FROM permissions
WHERE name IN (
    'blast_passports.create', 'blast_passports.update',
    'reports.view', 'reports.export', 'recommendations.view'
);

-- mine_surveyor
INSERT INTO role_permissions (role_id, permission_id)
SELECT '00000000-0000-0000-0000-000000000003', id FROM permissions
WHERE name IN ('media_assets.upload', 'reports.view', 'reports.export');

-- +goose Down
DELETE FROM role_permissions;
DELETE FROM permissions;
DELETE FROM roles WHERE id IN (
    '00000000-0000-0000-0000-000000000001',
    '00000000-0000-0000-0000-000000000002',
    '00000000-0000-0000-0000-000000000003'
);
