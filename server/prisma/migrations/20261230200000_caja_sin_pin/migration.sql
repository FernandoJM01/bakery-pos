-- Caja sin PIN (Fernando, 30 Dec 2026): when only the cashier and the
-- baker are in, the cashier may put cash in, and take some out up to a
-- per-shift limit, without a manager's PIN. Each such movement says so,
-- prints a «Comprobante de salida» and waits for the owner's review.
ALTER TABLE "cash_movement"
    ADD COLUMN "no_pin" BOOLEAN NOT NULL DEFAULT false,
    ADD COLUMN "urgent" BOOLEAN NOT NULL DEFAULT false,
    ADD COLUMN "urgent_reason" VARCHAR(200),
    ADD COLUMN "slip_folio" VARCHAR(30),
    ADD COLUMN "outside_rules" BOOLEAN NOT NULL DEFAULT false;

CREATE INDEX "cash_movement_no_pin_occurred_at_idx" ON "cash_movement" ("no_pin", "occurred_at");

-- The owner's review, written once (a movement itself is never updated).
CREATE TABLE "cash_movement_review" (
    "movement_id" UUID NOT NULL,
    "outcome" VARCHAR(20) NOT NULL,
    "note" VARCHAR(500),
    "reviewed_by_staff_id" UUID NOT NULL,
    "reviewed_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "cash_movement_review_pkey" PRIMARY KEY ("movement_id"),
    CONSTRAINT "cash_movement_review_outcome_check" CHECK ("outcome" IN ('REVIEWED', 'UNAUTHORIZED'))
);

ALTER TABLE "cash_movement_review"
    ADD CONSTRAINT "cash_movement_review_movement_id_fkey" FOREIGN KEY ("movement_id") REFERENCES "cash_movement"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    ADD CONSTRAINT "cash_movement_review_reviewed_by_staff_id_fkey" FOREIGN KEY ("reviewed_by_staff_id") REFERENCES "staff"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- What the cashier may do without a PIN, and the merma limits. One row.
CREATE TABLE "cash_settings" (
    "id" VARCHAR(20) NOT NULL DEFAULT 'default',
    "cash_in_no_pin" BOOLEAN NOT NULL DEFAULT true,
    "cash_out_no_pin_limit_cents" INTEGER NOT NULL DEFAULT 100000,
    "safe_drop_no_pin" BOOLEAN NOT NULL DEFAULT true,
    "bank_drop_no_pin" BOOLEAN NOT NULL DEFAULT true,
    "allow_urgent" BOOLEAN NOT NULL DEFAULT true,
    "merma_piece_limit" INTEGER NOT NULL DEFAULT 20,
    "merma_value_limit_cents" INTEGER NOT NULL DEFAULT 20000,
    "updated_at" TIMESTAMPTZ(6) NOT NULL,
    "updated_by_id" UUID,
    CONSTRAINT "cash_settings_pkey" PRIMARY KEY ("id")
);

-- pos_app: reviews are only added; the settings row is saved over.
GRANT SELECT, INSERT ON TABLE "cash_movement_review" TO pos_app;
GRANT SELECT, INSERT, UPDATE ON TABLE "cash_settings" TO pos_app;
