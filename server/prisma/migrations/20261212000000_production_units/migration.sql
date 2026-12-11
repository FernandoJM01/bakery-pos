-- Production units per product and the production log with undo (M20).

ALTER TABLE "product" ADD COLUMN "production_units" JSONB NOT NULL DEFAULT '[]';

-- Products that had pieces per tray on a variant start with a Charola unit.
-- The update bumps change_seq, so tills pull them again.
UPDATE "product" p
SET "production_units" = jsonb_build_array(
  jsonb_build_object('name', 'Charola', 'pieces', t.pieces, 'isDefault', true)
)
FROM (
  SELECT "product_id", MAX("units_per_tray") AS pieces
  FROM "product_variant"
  WHERE "units_per_tray" IS NOT NULL
  GROUP BY "product_id"
) t
WHERE p."id" = t."product_id";

CREATE TABLE "production_entry" (
    "id" UUID NOT NULL,
    "branch_id" UUID NOT NULL,
    "variant_id" UUID NOT NULL,
    "staff_id" UUID NOT NULL,
    "pieces" INTEGER NOT NULL,
    "unit_name" VARCHAR(30),
    "unit_pieces" INTEGER,
    "unit_halves" INTEGER,
    "note" VARCHAR(200),
    "occurred_at" TIMESTAMPTZ(6) NOT NULL,
    "undone_at" TIMESTAMPTZ(6),
    "undone_by_staff_id" UUID,
    "undo_reason" VARCHAR(200),
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "production_entry_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "production_entry_branch_id_occurred_at_idx" ON "production_entry"("branch_id", "occurred_at");

ALTER TABLE "production_entry" ADD CONSTRAINT "production_entry_branch_id_fkey" FOREIGN KEY ("branch_id") REFERENCES "branch"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "production_entry" ADD CONSTRAINT "production_entry_variant_id_fkey" FOREIGN KEY ("variant_id") REFERENCES "product_variant"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "production_entry" ADD CONSTRAINT "production_entry_staff_id_fkey" FOREIGN KEY ("staff_id") REFERENCES "staff"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "production_entry" ADD CONSTRAINT "production_entry_undone_by_staff_id_fkey" FOREIGN KEY ("undone_by_staff_id") REFERENCES "staff"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- pos_app: entries are written once and marked undone, never deleted.
GRANT SELECT, INSERT, UPDATE ON TABLE "production_entry" TO pos_app;
