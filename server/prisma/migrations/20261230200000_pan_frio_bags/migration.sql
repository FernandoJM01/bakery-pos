-- Pan frío sold in bags: a product can be a bag of N day-old pieces, and
-- packing moves pieces out of their lots into a lot of bags.

-- AlterEnum
ALTER TYPE "StockEventKind" ADD VALUE 'PACK_OUT';
ALTER TYPE "StockEventKind" ADD VALUE 'PACK_IN';

-- AlterTable
ALTER TABLE "product" ADD COLUMN "pack_size" INTEGER;
ALTER TABLE "product" ADD CONSTRAINT "product_pack_size_check"
  CHECK ("pack_size" IS NULL OR "pack_size" BETWEEN 2 AND 50);

-- CreateTable
CREATE TABLE "stock_pack" (
    "id" UUID NOT NULL,
    "branch_id" UUID NOT NULL,
    "pack_variant_id" UUID NOT NULL,
    "bags" INTEGER NOT NULL,
    "pieces" INTEGER NOT NULL,
    "staff_id" UUID NOT NULL,
    "occurred_at" TIMESTAMPTZ(6) NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "stock_pack_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "stock_pack_bags_check" CHECK ("bags" > 0)
);

-- CreateIndex
CREATE INDEX "stock_pack_branch_id_occurred_at_idx" ON "stock_pack"("branch_id", "occurred_at");

-- AddForeignKey
ALTER TABLE "stock_pack" ADD CONSTRAINT "stock_pack_branch_id_fkey" FOREIGN KEY ("branch_id") REFERENCES "branch"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "stock_pack" ADD CONSTRAINT "stock_pack_pack_variant_id_fkey" FOREIGN KEY ("pack_variant_id") REFERENCES "product_variant"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- pos_app: packings are only ever added.
GRANT SELECT, INSERT ON TABLE "stock_pack" TO pos_app;
