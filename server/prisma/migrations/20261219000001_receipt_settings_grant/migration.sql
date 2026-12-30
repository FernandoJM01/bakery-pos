-- pos_app: the ticket settings are one row that is saved over (an upsert
-- needs UPDATE); nothing here is deleted.
GRANT SELECT, INSERT, UPDATE ON TABLE "receipt_settings" TO pos_app;
