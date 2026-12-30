-- M28: each branch prints its own address and phone, and may print its own
-- name, footer, design, QR and logo; the rest comes from the company.
ALTER TABLE "branch" ADD COLUMN "phone" VARCHAR(30);

CREATE TABLE "branch_receipt" (
    "branch_id" UUID NOT NULL,
    "trade_name" VARCHAR(80),
    "footer" VARCHAR(160),
    "own_style" BOOLEAN NOT NULL DEFAULT false,
    "design" VARCHAR(20),
    "qr_url" VARCHAR(300),
    "logo" JSONB,
    "updated_at" TIMESTAMPTZ(6) NOT NULL,
    "updated_by_id" UUID,

    CONSTRAINT "branch_receipt_pkey" PRIMARY KEY ("branch_id")
);

ALTER TABLE "branch_receipt" ADD CONSTRAINT "branch_receipt_branch_id_fkey"
    FOREIGN KEY ("branch_id") REFERENCES "branch"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- pos_app: one row per branch, saved over; nothing is deleted.
GRANT SELECT, INSERT, UPDATE ON TABLE "branch_receipt" TO pos_app;

-- The address and phone the company's ticket printed move to the branch
-- when there is only one, so nothing changes on its tickets. With several
-- branches nobody can tell whose they were: the owner assigns them.
UPDATE "branch" b
SET "address" = COALESCE(NULLIF(b."address", ''), NULLIF(r."address", '')),
    "phone" = NULLIF(r."phone", '')
FROM "receipt_settings" r
WHERE r."id" = 'default'
  AND (SELECT count(*) FROM "branch") = 1;

-- Branch managers and the owner set their branch's ticket (Fernando,
-- 20 Dec 2026).
INSERT INTO "permission" ("key", "description") VALUES
    ('branches.ticket', 'Set what the branch''s tickets print')
ON CONFLICT ("key") DO NOTHING;

INSERT INTO "role_permission" ("role", "permission_key") VALUES
    ('OWNER', 'branches.ticket'),
    ('BRANCH_MANAGER', 'branches.ticket')
ON CONFLICT DO NOTHING;
