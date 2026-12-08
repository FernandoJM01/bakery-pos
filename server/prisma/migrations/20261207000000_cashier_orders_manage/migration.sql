-- Cashiers take customer orders at the till (decided by Fernando, 7 Dec 2026).
INSERT INTO "role_permission" ("role", "permission_key") VALUES
    ('CASHIER', 'orders.manage')
ON CONFLICT DO NOTHING;
