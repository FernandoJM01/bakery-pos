import { Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { v7 as uuidv7 } from 'uuid';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { ClockService } from '../common/clock.service';
import { localDay } from '../common/local-day';
import { PrismaService } from '../prisma/prisma.service';
import { assertDayOldRule } from './catalog.service';
import { DayOldRuleSetDto } from './dto/rules.dto';

const RULE_FIELDS = [
  'dayOldDiscountAfterDays',
  'dayOldDiscountBp',
  'dayOldWasteAfterDays',
] as const;

const notFound = (what: string) =>
  new NotFoundException({ code: 'NOT_FOUND', message: `${what} not found` });

type RuleRow = Prisma.ProductGetPayload<{
  include: { category: { select: { name: true; sortOrder: true } } };
}>;

function formatRule(p: RuleRow) {
  return {
    productId: p.id,
    categoryId: p.categoryId,
    categoryName: p.category.name,
    productName: p.name,
    isActive: p.isActive,
    dayOldDiscountAfterDays: p.dayOldDiscountAfterDays,
    dayOldDiscountBp: p.dayOldDiscountBp,
    dayOldWasteAfterDays: p.dayOldWasteAfterDays,
  };
}

/**
 * Day-old rules for many products at once, and costs that branch managers
 * enter (M5 brief 2, decided 4 Nov 2026).
 */
@Injectable()
export class CatalogRulesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ClockService,
  ) {}

  private async rules(where: Prisma.ProductWhereInput = {}) {
    const rows = await this.prisma.product.findMany({
      where,
      include: { category: { select: { name: true, sortOrder: true } } },
    });
    rows.sort(
      (a, b) =>
        a.category.sortOrder - b.category.sortOrder ||
        a.category.name.localeCompare(b.category.name) ||
        a.name.localeCompare(b.name),
    );
    return { items: rows.map(formatRule) };
  }

  listRules() {
    return this.rules();
  }

  /**
   * What the day-old rules are doing today (M29): each product's price, the
   * pieces now sold at the lower price and those that turn to waste
   * tomorrow, per branch, and what day-old sales brought in the last 30
   * days. A lot's age is today minus the day it was baked, in the branch's
   * own time zone.
   */
  async overview() {
    const now = this.clock.now();
    const branches = await this.prisma.branch.findMany({
      where: { isActive: true },
      select: { id: true, name: true, timezone: true },
      orderBy: { code: 'asc' },
    });
    const tz = branches[0]?.timezone ?? 'America/Mexico_City';
    const today = localDay(now, tz);
    const prices = await this.prisma.$queryRaw<
      { productId: string; priceCents: number }[]
    >`
      SELECT v.product_id::text AS "productId", MIN(v.price_cents)::int AS "priceCents"
      FROM product_variant v
      WHERE v.is_active
      GROUP BY v.product_id`;
    const lots = await this.prisma.$queryRaw<
      {
        branchId: string;
        discounted: number;
        wasteTomorrow: number;
        wasteCostCents: number;
      }[]
    >`
      WITH aged AS (
        SELECT l.branch_id, l.quantity_left AS q, v.cost_cents,
               p.day_old_discount_after_days AS after,
               p.day_old_waste_after_days AS waste,
               (${today}::date - l.produced_on) AS age
        FROM stock_lot l
        JOIN product_variant v ON v.id = l.variant_id
        JOIN product p ON p.id = v.product_id
        WHERE l.quantity_left > 0
      )
      SELECT branch_id::text AS "branchId",
        COALESCE(SUM(q) FILTER (WHERE after IS NOT NULL AND age >= after
          AND (waste IS NULL OR age < waste)), 0)::int AS discounted,
        COALESCE(SUM(q) FILTER (WHERE waste IS NOT NULL AND age = waste - 1), 0)::int AS "wasteTomorrow",
        COALESCE(SUM(q * COALESCE(cost_cents, 0)) FILTER (WHERE waste IS NOT NULL
          AND age = waste - 1), 0)::int AS "wasteCostCents"
      FROM aged GROUP BY branch_id`;
    const since = new Date(now.getTime() - 30 * 86_400_000);
    const [recovered] = await this.prisma.$queryRaw<
      { cents: number; units: number }[]
    >`
      SELECT COALESCE(SUM(sl.net_cents - sl.refunded_cents), 0)::int AS cents,
             COALESCE(SUM(sl.quantity - sl.refunded_quantity), 0)::int AS units
      FROM sale_line sl JOIN sale s ON s.id = sl.sale_id
      WHERE sl.day_old AND s.status <> 'VOIDED' AND s.occurred_at >= ${since}`;
    const byBranch = new Map(lots.map((l) => [l.branchId, l]));
    return {
      date: today,
      prices,
      branches: branches.map((b) => ({
        branchId: b.id,
        branchName: b.name,
        discountedUnits: byBranch.get(b.id)?.discounted ?? 0,
        wasteTomorrowUnits: byBranch.get(b.id)?.wasteTomorrow ?? 0,
        wasteTomorrowCostCents: byBranch.get(b.id)?.wasteCostCents ?? 0,
      })),
      recoveredCents: recovered?.cents ?? 0,
      recoveredUnits: recovered?.units ?? 0,
    };
  }

  async setRules(user: AuthenticatedUser, dto: DayOldRuleSetDto) {
    const rule = {
      dayOldDiscountAfterDays: dto.dayOldDiscountAfterDays,
      dayOldDiscountBp: dto.dayOldDiscountBp,
      dayOldWasteAfterDays: dto.dayOldWasteAfterDays,
    };
    assertDayOldRule(rule);
    const ids = [...new Set(dto.productIds)];
    await this.prisma.$transaction(async (tx) => {
      const products = await tx.product.findMany({
        where: { id: { in: ids } },
      });
      if (products.length !== ids.length) throw notFound('Product');
      const now = this.clock.now();
      for (const p of products) {
        const changes = Object.fromEntries(
          RULE_FIELDS.filter((f) => p[f] !== rule[f]).map((f) => [
            f,
            { old: p[f], new: rule[f] },
          ]),
        );
        if (Object.keys(changes).length === 0) continue;
        await tx.product.update({ where: { id: p.id }, data: rule });
        await tx.auditLog.create({
          data: {
            id: uuidv7(),
            occurredAt: now,
            action: 'catalog.product_updated',
            actorStaffId: user.staffId,
            entityType: 'product',
            entityId: p.id,
            data: { changes },
          },
        });
      }
    });
    return this.rules({ id: { in: ids } });
  }

  private costRow(
    v: Prisma.ProductVariantGetPayload<{
      include: { product: { include: { category: true } } };
    }>,
  ) {
    return {
      variantId: v.id,
      productName: v.product.name,
      variantName: v.name,
      categoryName: v.product.category.name,
      priceCents: v.priceCents,
      costCents: v.costCents,
    };
  }

  async listCosts() {
    const rows = await this.prisma.productVariant.findMany({
      where: { isActive: true, product: { isActive: true } },
      include: { product: { include: { category: true } } },
    });
    rows.sort(
      (a, b) =>
        a.product.category.sortOrder - b.product.category.sortOrder ||
        a.product.name.localeCompare(b.product.name) ||
        a.sortOrder - b.sortOrder,
    );
    return { items: rows.map((v) => this.costRow(v)) };
  }

  /**
   * The Costos screen (M29): every active size with its price, cost, when
   * the cost last changed and how many sold in the last 30 days, so the
   * missing costs that matter most come first.
   */
  async costsOverview() {
    const { items } = await this.listCosts();
    const since = new Date(this.clock.now().getTime() - 30 * 86_400_000);
    const [changed, sold] = await Promise.all([
      this.prisma.auditLog.groupBy({
        by: ['entityId'],
        where: { action: 'catalog.cost_changed', entityType: 'variant' },
        _max: { occurredAt: true },
      }),
      this.prisma.$queryRaw<{ variant: string; units: bigint }[]>`
        SELECT l.variant_id::text AS variant, SUM(l.quantity) AS units
        FROM sale_line l JOIN sale s ON s.id = l.sale_id
        WHERE s.occurred_at >= ${since}
        GROUP BY 1`,
    ]);
    const changedAt = new Map(
      changed.map((c) => [
        c.entityId,
        c._max.occurredAt?.toISOString() ?? null,
      ]),
    );
    const soldBy = new Map(sold.map((x) => [x.variant, Number(x.units)]));
    return {
      items: items.map((i) => ({
        ...i,
        costUpdatedAt: changedAt.get(i.variantId) ?? null,
        soldUnits30: soldBy.get(i.variantId) ?? 0,
      })),
    };
  }

  async setCost(
    user: AuthenticatedUser,
    variantId: string,
    costCents: number | null,
  ) {
    const v = await this.prisma.$transaction(async (tx) => {
      const before = await tx.productVariant.findUnique({
        where: { id: variantId },
      });
      if (!before) throw notFound('Variant');
      if (before.costCents !== costCents) {
        await tx.productVariant.update({
          where: { id: variantId },
          data: { costCents },
        });
        await tx.auditLog.create({
          data: {
            id: uuidv7(),
            occurredAt: this.clock.now(),
            action: 'catalog.cost_changed',
            actorStaffId: user.staffId,
            entityType: 'variant',
            entityId: variantId,
            data: { old: before.costCents, new: costCents },
          },
        });
      }
      return tx.productVariant.findUniqueOrThrow({
        where: { id: variantId },
        include: { product: { include: { category: true } } },
      });
    });
    return this.costRow(v);
  }
}
