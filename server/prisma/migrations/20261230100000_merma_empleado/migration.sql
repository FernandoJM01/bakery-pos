-- Merma for bread given to employees and bread that came out wrong
-- (Fernando, 30 Dec 2026). New reasons EMPLOYEE and DEFECTIVE are plain
-- strings in "reason"; these columns say who got the bread, why, and
-- which printed slip («Comprobante de merma») the lines belong to.
ALTER TABLE "stock_waste"
    ADD COLUMN "recipient_staff_id" UUID,
    ADD COLUMN "recipient_name" VARCHAR(60),
    ADD COLUMN "note" VARCHAR(200),
    ADD COLUMN "slip_id" UUID,
    ADD COLUMN "folio" VARCHAR(30),
    ADD COLUMN "price_cents" INTEGER,
    ADD COLUMN "approved_by" UUID;

CREATE INDEX "stock_waste_slip_id_idx" ON "stock_waste" ("slip_id");

-- Cashiers record merma at the till (employee bread, bread that came out
-- wrong). Big ones still need a manager's PIN on the tablet.
INSERT INTO "role_permission" ("role", "permission_key") VALUES
    ('CASHIER', 'stock.waste')
ON CONFLICT DO NOTHING;
