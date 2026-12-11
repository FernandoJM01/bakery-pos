-- M24: a manager reviews a cash difference once, with what happened.
ALTER TABLE "cash_shift"
  ADD COLUMN "reviewed_at" TIMESTAMPTZ(6),
  ADD COLUMN "reviewed_by_staff_id" UUID,
  ADD COLUMN "review_reason" VARCHAR(30),
  ADD COLUMN "charged_to_staff" BOOLEAN NOT NULL DEFAULT false;

ALTER TABLE "cash_shift"
  ADD CONSTRAINT "cash_shift_reviewed_by_staff_id_fkey"
  FOREIGN KEY ("reviewed_by_staff_id") REFERENCES "staff"("id")
  ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "cash_shift"
  ADD CONSTRAINT "cash_shift_review_reason_check"
  CHECK ("review_reason" IS NULL OR "review_reason" IN
    ('COUNT_ERROR', 'WRONG_CHANGE', 'UNRECORDED_WITHDRAWAL', 'OTHER'));
