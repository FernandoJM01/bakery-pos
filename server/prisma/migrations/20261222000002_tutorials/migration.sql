-- M31: first-time tutorials. What each person has already seen or skipped.
ALTER TABLE "staff" ADD COLUMN "tutorials" JSONB NOT NULL DEFAULT '{}';
