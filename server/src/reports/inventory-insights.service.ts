import { Injectable } from '@nestjs/common';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { PrismaService } from '../prisma/prisma.service';
import { daysBefore, daysBetween } from '../stock/fifo-days';
import { ReportsService } from './reports.service';

const n = (v: unknown) => Number(v ?? 0);

/** Every day from [from] to [to], both included. */
export function dayList(from: string, to: string): string[] {
  const days: string[] = [];
  for (let i = daysBetween(from, to); i >= 0; i--) days.push(daysBefore(to, i));
  return days;
}

/** A count line's difference: negative when pieces were missing. */
export const difference = (l: { expected: number; counted: number }) =>
  l.counted - l.expected;

/**
 * Products that keep coming out wrong (M29): two or more counts that did
 * not match in the period, the biggest net difference first.
 */
export function repeatMisses<
  T extends {
    branchName: string;
    variantId: string;
    productName: string;
    variantName: string;
    expected: number;
    counted: number;
    occurredAt: string;
  },
>(lines: T[]) {
  const groups = new Map<string, T[]>();
  for (const l of lines) {
    const k = `${l.branchName}|${l.variantId}`;
    groups.set(k, [...(groups.get(k) ?? []), l]);
  }
  return [...groups.values()]
    .map((g) => {
      const byTime = [...g].sort((a, b) =>
        a.occurredAt.localeCompare(b.occurredAt),
      );
      const misses = byTime.filter((l) => difference(l) !== 0).length;
      return {
        branchName: g[0].branchName,
        variantId: g[0].variantId,
        productName: g[0].productName,
        variantName: g[0].variantName,
        counts: g.length,
        misses,
        netUnits: g.reduce((s, l) => s + difference(l), 0),
        /** The last six counts, oldest first: -1 short, 0 exact, 1 over. */
        pattern: byTime.slice(-6).map((l) => Math.sign(difference(l))),
      };
    })
    .filter((x) => x.misses >= 2)
    .sort(
      (a, b) =>
        Math.abs(b.netUnits) - Math.abs(a.netUnits) || b.misses - a.misses,
    );
}

/**
 * The back office's Merma, Conteos and Costos screens (M29): what was
 * thrown away and why, how the counts compare with the system, and which
 * costs are missing or leave little margin.
 */
@Injectable()
export class InventoryInsightsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly reports: ReportsService,
  ) {}

  async waste(
    user: AuthenticatedUser,
    q: { from: string; to: string; branchId?: string },
    limit = 500,
  ) {
    this.reports.range(q.from, q.to);
    const scope = this.reports.branches(user, q.branchId);
    const local = (col: string) => `(${col} AT TIME ZONE b.timezone)::date`;
    const span = daysBetween(q.from, q.to) + 1;
    const prevTo = daysBefore(q.from, 1);
    const prevFrom = daysBefore(prevTo, span - 1);

    const byDay = await this.prisma.$queryRawUnsafe<
      {
        day: string;
        reason: string;
        units: bigint;
        cost: bigint;
        uncosted: bigint;
      }[]
    >(
      `SELECT to_char(${local('w.occurred_at')}, 'YYYY-MM-DD') AS day, w.reason,
         SUM(w.quantity) AS units, SUM(w.quantity * COALESCE(w.cost_cents, 0)) AS cost,
         SUM(CASE WHEN w.cost_cents IS NULL THEN w.quantity ELSE 0 END) AS uncosted
       FROM stock_waste w JOIN branch b ON b.id = w.branch_id
       WHERE ${local('w.occurred_at')} BETWEEN $1::date AND $2::date
       ${scope ? 'AND w.branch_id = ANY($3::uuid[])' : ''}
       GROUP BY 1, 2`,
      q.from,
      q.to,
      ...(scope ? [scope] : []),
    );
    const prev = await this.prisma.$queryRawUnsafe<
      { units: bigint; cost: bigint }[]
    >(
      `SELECT COALESCE(SUM(w.quantity), 0) AS units,
         COALESCE(SUM(w.quantity * COALESCE(w.cost_cents, 0)), 0) AS cost
       FROM stock_waste w JOIN branch b ON b.id = w.branch_id
       WHERE ${local('w.occurred_at')} BETWEEN $1::date AND $2::date
       ${scope ? 'AND w.branch_id = ANY($3::uuid[])' : ''}`,
      prevFrom,
      prevTo,
      ...(scope ? [scope] : []),
    );
    const byVariant = await this.prisma.$queryRawUnsafe<
      {
        variant: string;
        product: string;
        product_name: string;
        variant_name: string;
        units: bigint;
        cost: bigint;
        uncosted: bigint;
      }[]
    >(
      `SELECT v.id::text AS variant, p.id::text AS product, p.name AS product_name,
         v.name AS variant_name, SUM(w.quantity) AS units,
         SUM(w.quantity * COALESCE(w.cost_cents, 0)) AS cost,
         SUM(CASE WHEN w.cost_cents IS NULL THEN w.quantity ELSE 0 END) AS uncosted
       FROM stock_waste w JOIN branch b ON b.id = w.branch_id
       JOIN product_variant v ON v.id = w.variant_id JOIN product p ON p.id = v.product_id
       WHERE ${local('w.occurred_at')} BETWEEN $1::date AND $2::date
       ${scope ? 'AND w.branch_id = ANY($3::uuid[])' : ''}
       GROUP BY 1, 2, 3, 4`,
      q.from,
      q.to,
      ...(scope ? [scope] : []),
    );
    const produced = await this.prisma.$queryRawUnsafe<
      { variant: string; units: bigint }[]
    >(
      `SELECT e.variant_id::text AS variant, SUM(e.quantity) AS units
       FROM stock_event e JOIN branch b ON b.id = e.branch_id
       WHERE e.kind = 'PRODUCTION'
         AND ${local('e.occurred_at')} BETWEEN $1::date AND $2::date
         ${scope ? 'AND e.branch_id = ANY($3::uuid[])' : ''}
       GROUP BY 1`,
      q.from,
      q.to,
      ...(scope ? [scope] : []),
    );
    const byBranch = await this.prisma.$queryRawUnsafe<
      { name: string; units: bigint; cost: bigint }[]
    >(
      `SELECT b.name, SUM(w.quantity) AS units,
         SUM(w.quantity * COALESCE(w.cost_cents, 0)) AS cost
       FROM stock_waste w JOIN branch b ON b.id = w.branch_id
       WHERE ${local('w.occurred_at')} BETWEEN $1::date AND $2::date
       ${scope ? 'AND w.branch_id = ANY($3::uuid[])' : ''}
       GROUP BY 1 ORDER BY 2 DESC`,
      q.from,
      q.to,
      ...(scope ? [scope] : []),
    );
    const items = await this.prisma.$queryRawUnsafe<
      {
        id: string;
        occurred_at: Date;
        branch_name: string;
        staff_name: string | null;
        product_name: string;
        variant_name: string;
        quantity: number;
        reason: string;
        cost_cents: number | null;
        price_cents: number | null;
        recipient: string | null;
        note: string | null;
        folio: string | null;
      }[]
    >(
      `SELECT w.id::text AS id, w.occurred_at, b.name AS branch_name,
         s.display_name AS staff_name, p.name AS product_name, v.name AS variant_name,
         w.quantity, w.reason, w.cost_cents, w.price_cents,
         COALESCE(r.display_name, w.recipient_name) AS recipient, w.note, w.folio
       FROM stock_waste w JOIN branch b ON b.id = w.branch_id
       LEFT JOIN staff r ON r.id = w.recipient_staff_id
       JOIN product_variant v ON v.id = w.variant_id JOIN product p ON p.id = v.product_id
       LEFT JOIN staff s ON s.id = w.staff_id
       WHERE ${local('w.occurred_at')} BETWEEN $1::date AND $2::date
       ${scope ? 'AND w.branch_id = ANY($3::uuid[])' : ''}
       ORDER BY w.occurred_at DESC, w.id DESC LIMIT ${Math.trunc(limit)}`,
      q.from,
      q.to,
      ...(scope ? [scope] : []),
    );

    // Bread given to employees, per person (30 Dec 2026).
    const byRecipient = await this.prisma.$queryRawUnsafe<
      {
        name: string;
        times: bigint;
        units: bigint;
        value: bigint;
        cost: bigint;
        uncosted: bigint;
        recorded_by: string | null;
      }[]
    >(
      `SELECT COALESCE(r.display_name, NULLIF(w.recipient_name, ''), '—') AS name,
         COUNT(DISTINCT COALESCE(w.slip_id, w.id)) AS times, SUM(w.quantity) AS units,
         SUM(w.quantity * COALESCE(w.price_cents, v.price_cents)) AS value,
         SUM(w.quantity * COALESCE(w.cost_cents, 0)) AS cost,
         SUM(CASE WHEN w.cost_cents IS NULL THEN w.quantity ELSE 0 END) AS uncosted,
         string_agg(DISTINCT s.display_name, ', ') AS recorded_by
       FROM stock_waste w JOIN branch b ON b.id = w.branch_id
       JOIN product_variant v ON v.id = w.variant_id
       LEFT JOIN staff r ON r.id = w.recipient_staff_id
       LEFT JOIN staff s ON s.id = w.staff_id
       WHERE w.reason = 'EMPLOYEE'
         AND ${local('w.occurred_at')} BETWEEN $1::date AND $2::date
       ${scope ? 'AND w.branch_id = ANY($3::uuid[])' : ''}
       GROUP BY 1 ORDER BY 4 DESC, 3 DESC`,
      q.from,
      q.to,
      ...(scope ? [scope] : []),
    );

    const producedBy = new Map(produced.map((p) => [p.variant, n(p.units)]));
    const reasons = new Map<string, { units: number; costCents: number }>();
    const days = new Map(
      dayList(q.from, q.to).map((d) => [
        d,
        {
          date: d,
          units: 0,
          costCents: 0,
          byReason: Object.create(null) as Record<string, number>,
        },
      ]),
    );
    let units = 0;
    let cost = 0;
    let uncosted = 0;
    for (const r of byDay) {
      const u = n(r.units);
      const c = n(r.cost);
      units += u;
      cost += c;
      uncosted += n(r.uncosted);
      const reason = reasons.get(r.reason) ?? { units: 0, costCents: 0 };
      reason.units += u;
      reason.costCents += c;
      reasons.set(r.reason, reason);
      const day = days.get(r.day);
      if (day) {
        day.units += u;
        day.costCents += c;
        day.byReason[r.reason] = (day.byReason[r.reason] ?? 0) + c;
      }
    }
    const producedUnits = [...producedBy.values()].reduce((a, b) => a + b, 0);

    return {
      from: q.from,
      to: q.to,
      totals: {
        units,
        costCents: cost,
        uncostedUnits: uncosted,
        uncostedProducts: byVariant.filter((v) => n(v.uncosted) > 0).length,
        producedUnits,
      },
      previous: {
        from: prevFrom,
        to: prevTo,
        units: n(prev[0]?.units),
        costCents: n(prev[0]?.cost),
      },
      byBranch: byBranch.map((b) => ({
        name: b.name,
        units: n(b.units),
        costCents: n(b.cost),
      })),
      byReason: [...reasons.entries()]
        .map(([reason, r]) => ({ reason, ...r }))
        .sort((a, b) => b.costCents - a.costCents || b.units - a.units),
      byDay: [...days.values()],
      top: byVariant
        .map((v) => ({
          variantId: v.variant,
          productId: v.product,
          productName: v.product_name,
          variantName: v.variant_name,
          units: n(v.units),
          costCents: n(v.cost),
          producedUnits: producedBy.get(v.variant) ?? 0,
        }))
        .sort((a, b) => b.costCents - a.costCents || b.units - a.units)
        .slice(0, 30),
      items: items.map((w) => ({
        id: w.id,
        occurredAt: w.occurred_at.toISOString(),
        branchName: w.branch_name,
        staffName: w.staff_name ?? '',
        productName: w.product_name,
        variantName: w.variant_name,
        quantity: w.quantity,
        reason: w.reason,
        costCents: w.cost_cents == null ? null : w.cost_cents * w.quantity,
        valueCents: w.price_cents == null ? null : w.price_cents * w.quantity,
        recipient: w.recipient,
        note: w.note,
        folio: w.folio,
      })),
      byRecipient: byRecipient.map((r) => ({
        name: r.name,
        times: n(r.times),
        units: n(r.units),
        valueCents: n(r.value),
        costCents: n(r.cost),
        uncostedUnits: n(r.uncosted),
        recordedBy: r.recorded_by ?? '',
      })),
    };
  }

  async counts(
    user: AuthenticatedUser,
    q: { from: string; to: string; branchId?: string },
    limit = 500,
  ) {
    this.reports.range(q.from, q.to);
    const scope = this.reports.branches(user, q.branchId);
    const rows = await this.prisma.$queryRawUnsafe<
      {
        count_id: string;
        occurred_at: Date;
        branch_name: string;
        staff_name: string | null;
        variant_id: string;
        product_name: string;
        variant_name: string;
        expected: number;
        counted: number;
        cost_cents: number | null;
      }[]
    >(
      `SELECT c.id::text AS count_id, c.occurred_at, b.name AS branch_name,
         s.display_name AS staff_name, v.id::text AS variant_id,
         p.name AS product_name, v.name AS variant_name, l.expected, l.counted,
         v.cost_cents
       FROM stock_count_line l JOIN stock_count c ON c.id = l.count_id
       JOIN branch b ON b.id = c.branch_id
       JOIN product_variant v ON v.id = l.variant_id JOIN product p ON p.id = v.product_id
       LEFT JOIN staff s ON s.id = c.staff_id
       WHERE (c.occurred_at AT TIME ZONE b.timezone)::date BETWEEN $1::date AND $2::date
       ${scope ? 'AND c.branch_id = ANY($3::uuid[])' : ''}
       ORDER BY c.occurred_at DESC, p.name, v.name`,
      q.from,
      q.to,
      ...(scope ? [scope] : []),
    );
    const lines = rows.map((r) => ({
      countId: r.count_id,
      occurredAt: r.occurred_at.toISOString(),
      branchName: r.branch_name,
      staffName: r.staff_name ?? '',
      variantId: r.variant_id,
      productName: r.product_name,
      variantName: r.variant_name,
      expected: r.expected,
      counted: r.counted,
      difference: r.counted - r.expected,
      costCents:
        r.cost_cents == null ? null : (r.counted - r.expected) * r.cost_cents,
    }));

    // What has stock now but nobody counted in the 30 days up to [to].
    const since = daysBefore(q.to, 29);
    const uncounted = await this.prisma.$queryRawUnsafe<
      {
        branch_name: string;
        product_name: string;
        variant_name: string;
        on_hand: bigint;
      }[]
    >(
      `SELECT b.name AS branch_name, p.name AS product_name, v.name AS variant_name,
         SUM(e.quantity) AS on_hand
       FROM stock_event e JOIN branch b ON b.id = e.branch_id
       JOIN product_variant v ON v.id = e.variant_id JOIN product p ON p.id = v.product_id
       WHERE v.is_active AND p.is_active
         ${scope ? 'AND e.branch_id = ANY($3::uuid[])' : ''}
         AND NOT EXISTS (
           SELECT 1 FROM stock_count_line l JOIN stock_count c ON c.id = l.count_id
           WHERE c.branch_id = e.branch_id AND l.variant_id = e.variant_id
             AND (c.occurred_at AT TIME ZONE b.timezone)::date BETWEEN $1::date AND $2::date)
       GROUP BY 1, 2, 3
       HAVING SUM(e.quantity) > 0
       ORDER BY 4 DESC, 2, 3`,
      since,
      q.to,
      ...(scope ? [scope] : []),
    );

    const short = lines.filter((l) => l.difference < 0);
    const over = lines.filter((l) => l.difference > 0);
    return {
      from: q.from,
      to: q.to,
      totals: {
        counts: new Set(lines.map((l) => l.countId)).size,
        lines: lines.length,
        exact: lines.length - short.length - over.length,
        short: short.length,
        over: over.length,
        shortUnits: short.reduce((s, l) => s + l.difference, 0),
        overUnits: over.reduce((s, l) => s + l.difference, 0),
        netUnits: lines.reduce((s, l) => s + l.difference, 0),
        netCostCents: lines.reduce((s, l) => s + (l.costCents ?? 0), 0),
      },
      lines: lines.slice(0, limit),
      repeat: repeatMisses(lines).slice(0, 10),
      uncounted: uncounted.map((u) => ({
        branchName: u.branch_name,
        productName: u.product_name,
        variantName: u.variant_name,
        onHand: n(u.on_hand),
      })),
    };
  }
}
