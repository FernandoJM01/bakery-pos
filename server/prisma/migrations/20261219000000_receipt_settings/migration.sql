-- M28: the ticket's design, business details and logo, one row.
CREATE TABLE "receipt_settings" (
    "id" VARCHAR(20) NOT NULL DEFAULT 'default',
    "design" VARCHAR(20) NOT NULL DEFAULT 'classic',
    "trade_name" VARCHAR(80) NOT NULL DEFAULT '',
    "legal_name" VARCHAR(120) NOT NULL DEFAULT '',
    "rfc" VARCHAR(13) NOT NULL DEFAULT '',
    "address" VARCHAR(200) NOT NULL DEFAULT '',
    "phone" VARCHAR(30) NOT NULL DEFAULT '',
    "footer" VARCHAR(160) NOT NULL DEFAULT '',
    "qr_url" VARCHAR(300) NOT NULL DEFAULT '',
    "logo" JSONB,
    "updated_at" TIMESTAMPTZ(6) NOT NULL,
    "updated_by_id" UUID,

    CONSTRAINT "receipt_settings_pkey" PRIMARY KEY ("id")
);
