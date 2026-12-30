-- M30: the tablets update the till app by themselves from the server.
CREATE TABLE "app_release" (
    "id" UUID NOT NULL,
    "version_code" INTEGER NOT NULL,
    "version_name" VARCHAR(40) NOT NULL,
    "size_bytes" INTEGER NOT NULL,
    "sha256" CHAR(64) NOT NULL,
    "notes" VARCHAR(300) NOT NULL DEFAULT '',
    "active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "created_by_id" UUID,

    CONSTRAINT "app_release_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "app_release_version_code_key" ON "app_release"("version_code");

-- pos_app: versions are added and withdrawn, never deleted.
GRANT SELECT, INSERT, UPDATE ON TABLE "app_release" TO pos_app;

ALTER TABLE "device"
  ADD COLUMN "update_status" VARCHAR(20),
  ADD COLUMN "update_message" VARCHAR(200),
  ADD COLUMN "update_version_code" INTEGER,
  ADD COLUMN "update_reported_at" TIMESTAMPTZ(6);
