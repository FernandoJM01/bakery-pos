-- Back office sessions kept in an HttpOnly cookie (approved by Fernando,
-- 11 Dec 2026): "Mantener sesión iniciada" and the idle limit.
ALTER TABLE "auth_session" ADD COLUMN "persistent" BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE "auth_session" ADD COLUMN "last_used_at" TIMESTAMPTZ(6);
