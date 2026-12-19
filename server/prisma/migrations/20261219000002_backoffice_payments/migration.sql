-- M28: a payment taken in the back office says how it came in and why.
ALTER TABLE "prepaid_entry" ADD COLUMN "method" VARCHAR(12);
ALTER TABLE "prepaid_entry" ADD COLUMN "note" VARCHAR(120);
