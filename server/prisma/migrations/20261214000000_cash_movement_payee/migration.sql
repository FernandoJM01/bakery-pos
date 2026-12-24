-- M27: a salida says who was paid; new reasons need no schema change
-- (the reason column is free text, checked by the API).
ALTER TABLE "cash_movement" ADD COLUMN "payee" VARCHAR(80);
