-- M29: what each till still has to send, as it last told the server.
ALTER TABLE "device"
  ADD COLUMN "pending_records" INTEGER,
  ADD COLUMN "pending_reported_at" TIMESTAMPTZ(6);
