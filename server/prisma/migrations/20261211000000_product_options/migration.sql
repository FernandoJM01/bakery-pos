-- Flavors and other options (approved by Fernando, 11 Dec 2026): a product
-- says what its variants are, and a variant may carry its own photo.
CREATE TYPE "product_option_kind" AS ENUM ('FLAVOR', 'SIZE', 'FILLING', 'PRESENTATION', 'OTHER');

ALTER TABLE "product" ADD COLUMN "option_kind" "product_option_kind";

ALTER TABLE "product_variant" ADD COLUMN "photo_id" UUID;

ALTER TABLE "product_variant" ADD CONSTRAINT "product_variant_photo_id_fkey"
    FOREIGN KEY ("photo_id") REFERENCES "photo"("id") ON DELETE SET NULL ON UPDATE CASCADE;
