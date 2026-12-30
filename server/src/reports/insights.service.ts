import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { ClockService } from '../common/clock.service';
import { localDay } from '../common/local-day';
import { PrismaService } from '../prisma/prisma.service';
import {
  NORMAL_WEEKS,
  Tick,
  addDays,
  cumulativeByHour,
  hhmm,
  lostAfter,
  mean,
  movers,
  sameWeekdays,
  soldOutMinute,
  suggest,
} from './insights';
import { ReportsService } from './reports.service';

const n = (v: unknown) => Number(v ?? 0);

interface Line extends Tick {
  /** Sold through a pedido rather than over the counter. */
  order: boolean;
  netCents: number;
}

interface DayOf {
  produced: number;
  wasted: number;
  lines: Line[];
}

/**
 * ¿Cómo vamos? and Producción vs venta (M28): today against a normal day
 * (the average of the last [NORMAL_WEEKS] same weekdays), what ran out,
 * and how much to make tomorrow.
 */
@Injectable()
export class InsightsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ClockService,
    private readonly reports: ReportsService,
  ) {}

  private filter(scope: string[] | null, column: string) {
    return scope
      ? Prisma.sql`AND ${Prisma.raw(column)} = ANY(${scope}::uuid[])`
      : Prisma.empty;
  }

  /** The day asked for (or today, in the branch's zone) and the minute now. */
  private async when(scope: string[] | null, date?: string) {
    const tz =
      (
        await this.prisma.branch.findFirst({
          where: scope ? { id: { in: scope } } : {},
          orderBy: { code: 'asc' },
        })
      )?.timezone ?? 'America/Mexico_City';
    const now = this.clock.now();
    const today = localDay(now, tz);
    const day = date ?? today;
    if (day !== today) return { day, today, cutoff: 24 * 60 - 1 };
    const [h, m] = new Intl.DateTimeFormat('en-GB', {
      timeZone: tz,
      hour: '2-digit',
      minute: '2-digit',
      hourCycle: 'h23',
    })
      .format(now)
      .split(':')
      .map(Number);
    return { day, today, cutoff: h * 60 + m };
  }

  /** Per day and product: made, thrown away and each sale line. */
  private async days(
    scope: string[] | null,
    dates: string[],
    variantId?: string,
  ) {
    const only = variantId
      ? Prisma.sql`AND l.variant_id = ${variantId}::uuid`
      : Prisma.empty;
    const lines = await this.prisma.$queryRaw<
      {
        d: string;
        v: string;
        minute: number;
        qty: number;
        net: number;
        ord: boolean;
      }[]
    >`SELECT to_char(s.occurred_at AT TIME ZONE b.timezone, 'YYYY-MM-DD') AS d,
        l.variant_id::text AS v,
        (EXTRACT(HOUR FROM s.occurred_at AT TIME ZONE b.timezone) * 60
          + EXTRACT(MINUTE FROM s.occurred_at AT TIME ZONE b.timezone))::int AS minute,
        l.quantity AS qty, l.net_cents AS net, s.order_ticket_id IS NOT NULL AS ord
      FROM sale_line l JOIN sale s ON s.id = l.sale_id JOIN branch b ON b.id = s.branch_id
      WHERE NOT l.day_old
        AND (s.occurred_at AT TIME ZONE b.timezone)::date = ANY(${dates}::date[])
        ${only} ${this.filter(scope, 's.branch_id')}`;
    const onlyP = variantId
      ? Prisma.sql`AND p.variant_id = ${variantId}::uuid`
      : Prisma.empty;
    const made = await this.prisma.$queryRaw<
      { d: string; v: string; qty: bigint }[]
    >`SELECT to_char(p.occurred_at AT TIME ZONE b.timezone, 'YYYY-MM-DD') AS d,
        p.variant_id::text AS v, SUM(p.pieces) AS qty
      FROM production_entry p JOIN branch b ON b.id = p.branch_id
      WHERE p.undone_at IS NULL
        AND (p.occurred_at AT TIME ZONE b.timezone)::date = ANY(${dates}::date[])
        ${onlyP} ${this.filter(scope, 'p.branch_id')}
      GROUP BY 1, 2`;
    const onlyW = variantId
      ? Prisma.sql`AND w.variant_id = ${variantId}::uuid`
      : Prisma.empty;
    const waste = await this.prisma.$queryRaw<
      { d: string; v: string; qty: bigint }[]
    >`SELECT to_char(w.occurred_at AT TIME ZONE b.timezone, 'YYYY-MM-DD') AS d,
        w.variant_id::text AS v, SUM(w.quantity) AS qty
      FROM stock_waste w JOIN branch b ON b.id = w.branch_id
      WHERE (w.occurred_at AT TIME ZONE b.timezone)::date = ANY(${dates}::date[])
        ${onlyW} ${this.filter(scope, 'w.branch_id')}
      GROUP BY 1, 2`;
    const out = new Map<string, Map<string, DayOf>>();
    const at = (d: string, v: string) => {
      let byV = out.get(d);
      if (!byV) out.set(d, (byV = new Map<string, DayOf>()));
      let x = byV.get(v);
      if (!x) byV.set(v, (x = { produced: 0, wasted: 0, lines: [] }));
      return x;
    };
    for (const l of lines) {
      at(l.d, l.v).lines.push({
        minute: n(l.minute),
        quantity: n(l.qty),
        netCents: n(l.net),
        order: l.ord,
      });
    }
    for (const m of made) at(m.d, m.v).produced = n(m.qty);
    for (const w of waste) at(w.d, w.v).wasted = n(w.qty);
    const empty = new Map<string, DayOf>();
    return { get: (d: string) => out.get(d) ?? empty, at };
  }

  /** Pieces promised in pedidos for [date], per product. */
  private async orderPieces(scope: string[] | null, date: string) {
    const rows = await this.prisma.$queryRaw<
      { v: string; qty: bigint; tickets: bigint; first: string | null }[]
    >`SELECT l.variant_id::text AS v, SUM(l.quantity) AS qty,
        COUNT(DISTINCT t.id) AS tickets, MIN(t.pickup_time) AS first
      FROM order_ticket t JOIN order_ticket_line l ON l.ticket_id = t.id
      WHERE t.due_date = ${date}::date AND t.status = 'PENDING'
        ${this.filter(scope, 't.branch_id')}
      GROUP BY ROLLUP(1)`;
    const byVariant = new Map<string, number>();
    let total = { pieces: 0, tickets: 0, first: null as string | null };
    for (const r of rows) {
      if (r.v == null) {
        total = { pieces: n(r.qty), tickets: n(r.tickets), first: r.first };
      } else {
        byVariant.set(r.v, n(r.qty));
      }
    }
    return { byVariant, ...total };
  }

  private async names(ids: string[]) {
    const vs = await this.prisma.productVariant.findMany({
      where: { id: { in: ids } },
      include: { product: { include: { category: true } } },
    });
    return new Map(
      vs.map((v) => [
        v.id,
        {
          name:
            v.name === 'Pieza'
              ? v.product.name
              : `${v.product.name} · ${v.name}`,
          category: v.product.category?.name ?? '',
        },
      ]),
    );
  }

  /** Producción vs venta for [date], with tomorrow's suggestion. */
  async production(
    user: AuthenticatedUser,
    q: { date?: string; branchId?: string },
  ) {
    const scope = this.reports.branches(user, q.branchId);
    const { day } = await this.when(scope, q.date);
    const tomorrow = addDays(day, 1);
    const pastToday = sameWeekdays(day, NORMAL_WEEKS);
    const pastTomorrow = sameWeekdays(tomorrow, NORMAL_WEEKS);
    const data = await this.days(scope, [
      ...new Set([day, ...pastToday, ...pastTomorrow]),
    ]);
    const orders = await this.orderPieces(scope, tomorrow);
    const today = data.get(day);
    const ids = new Set<string>(today.keys());
    for (const d of pastTomorrow)
      for (const v of data.get(d).keys()) ids.add(v);
    for (const v of orders.byVariant.keys()) ids.add(v);
    // Only what the bakery makes: a product never registered in Producción
    // (drinks, bought-in goods) is left out of made against sold.
    const baked = (v: string) =>
      orders.byVariant.has(v) ||
      [day, ...pastToday, ...pastTomorrow].some(
        (d) => (data.get(d).get(v)?.produced ?? 0) > 0,
      );
    const names = await this.names([...ids]);

    const items = [...ids].filter(baked).map((v) => {
      const t = today.get(v) ?? { produced: 0, wasted: 0, lines: [] };
      const sold = t.lines.reduce((a, l) => a + l.quantity, 0);
      const net = t.lines.reduce((a, l) => a + l.netCents, 0);
      const out = soldOutMinute(t.produced, t.lines);
      const lostPieces =
        out == null
          ? 0
          : lostAfter(
              out,
              pastToday.map((d) => data.get(d).get(v)?.lines ?? []),
            );
      const unit = sold ? net / sold : 0;
      const s = suggest(
        pastTomorrow.map((d) => {
          const x = data.get(d).get(v);
          const counter = (x?.lines ?? []).filter((l) => !l.order);
          return {
            date: d,
            produced: x?.produced ?? 0,
            sold: counter.reduce((a, l) => a + l.quantity, 0),
            soldOut: soldOutMinute(x?.produced ?? 0, x?.lines ?? []) != null,
          };
        }),
        orders.byVariant.get(v) ?? 0,
      );
      return {
        variantId: v,
        name: names.get(v)?.name ?? '',
        category: names.get(v)?.category ?? '',
        produced: t.produced,
        sold,
        left: Math.max(0, t.produced - sold - t.wasted),
        wasted: t.wasted,
        soldOutAt: out == null ? null : hhmm(out),
        lostPieces,
        lostCents: Math.round(lostPieces * unit),
        suggested: s.suggested,
        orderPieces: s.orderPieces,
      };
    });
    items.sort(
      (a, b) =>
        b.produced - a.produced ||
        b.sold - a.sold ||
        a.name.localeCompare(b.name),
    );
    const sum = (f: (x: (typeof items)[number]) => number) =>
      items.reduce((a, x) => a + f(x), 0);
    return {
      date: day,
      tomorrow,
      normalDates: pastTomorrow,
      produced: sum((x) => x.produced),
      sold: sum((x) => x.sold),
      left: sum((x) => x.left),
      wasted: sum((x) => x.wasted),
      lostCents: sum((x) => x.lostCents),
      soldOutCount: items.filter((x) => x.soldOutAt != null).length,
      suggested: sum((x) => x.suggested),
      orderPieces: orders.pieces,
      orderTickets: orders.tickets,
      items,
    };
  }

  /** One product: how today went, the normal days, and tomorrow's sum. */
  async productionItem(
    user: AuthenticatedUser,
    q: { date?: string; branchId?: string; variantId: string },
  ) {
    const scope = this.reports.branches(user, q.branchId);
    const { day } = await this.when(scope, q.date);
    const tomorrow = addDays(day, 1);
    const pastToday = sameWeekdays(day, NORMAL_WEEKS);
    const pastTomorrow = sameWeekdays(tomorrow, NORMAL_WEEKS);
    const data = await this.days(
      scope,
      [...new Set([day, ...pastToday, ...pastTomorrow])],
      q.variantId,
    );
    const orders = await this.orderPieces(scope, tomorrow);
    const names = await this.names([q.variantId]);
    const of = (d: string) =>
      data.get(d).get(q.variantId) ?? { produced: 0, wasted: 0, lines: [] };
    const t = of(day);
    const sold = t.lines.reduce((a, l) => a + l.quantity, 0);
    const net = t.lines.reduce((a, l) => a + l.netCents, 0);
    const out = soldOutMinute(t.produced, t.lines);
    const lostPieces =
      out == null
        ? 0
        : lostAfter(
            out,
            pastToday.map((d) => of(d).lines),
          );
    const normalCurve = pastToday.map((d) => cumulativeByHour(of(d).lines));
    const row = (d: string) => {
      const x = of(d);
      const s = x.lines.reduce((a, l) => a + l.quantity, 0);
      const o = soldOutMinute(x.produced, x.lines);
      return {
        date: d,
        produced: x.produced,
        sold: s,
        soldOutAt: o == null ? null : hhmm(o),
        left: Math.max(0, x.produced - s - x.wasted),
        wasted: x.wasted,
      };
    };
    const s = suggest(
      pastTomorrow.map((d) => {
        const x = of(d);
        return {
          date: d,
          produced: x.produced,
          sold: x.lines
            .filter((l) => !l.order)
            .reduce((a, l) => a + l.quantity, 0),
          soldOut: soldOutMinute(x.produced, x.lines) != null,
        };
      }),
      orders.byVariant.get(q.variantId) ?? 0,
    );
    return {
      date: day,
      tomorrow,
      variantId: q.variantId,
      name: names.get(q.variantId)?.name ?? '',
      category: names.get(q.variantId)?.category ?? '',
      produced: t.produced,
      sold,
      wasted: t.wasted,
      soldOutAt: out == null ? null : hhmm(out),
      lostPieces,
      lostCents: sold ? Math.round((lostPieces * net) / sold) : 0,
      hours: cumulativeByHour(t.lines),
      normalHours: Array.from({ length: 24 }, (_, h) =>
        Math.round(mean(normalCurve.map((c) => c[h]))),
      ),
      past: pastToday.map(row),
      suggestion: s,
    };
  }

  /** ¿Cómo vamos? */
  async pulse(
    user: AuthenticatedUser,
    q: { date?: string; branchId?: string },
  ) {
    const scope = this.reports.branches(user, q.branchId);
    const { day, cutoff } = await this.when(scope, q.date);
    const past = sameWeekdays(day, 8);
    const normal = past.slice(0, NORMAL_WEEKS);
    const dates = [day, ...past];
    const cut = hhmm(cutoff);
    const f = this.filter(scope, 's.branch_id');
    const local = Prisma.sql`(s.occurred_at AT TIME ZONE b.timezone)`;
    const totals = await this.prisma.$queryRaw<
      {
        d: string;
        tickets_cut: bigint;
        net_cut: bigint | null;
        net: bigint | null;
      }[]
    >`SELECT to_char(${local}, 'YYYY-MM-DD') AS d,
        COUNT(*) FILTER (WHERE ${local}::time <= ${cut}::time) AS tickets_cut,
        SUM(s.total_cents) FILTER (WHERE ${local}::time <= ${cut}::time) AS net_cut,
        SUM(s.total_cents) AS net
      FROM sale s JOIN branch b ON b.id = s.branch_id
      WHERE ${local}::date = ANY(${dates}::date[]) ${f}
      GROUP BY 1`;
    const hourly = await this.prisma.$queryRaw<
      { d: string; h: number; net: bigint }[]
    >`SELECT to_char(${local}, 'YYYY-MM-DD') AS d, EXTRACT(HOUR FROM ${local})::int AS h,
        SUM(s.total_cents) AS net
      FROM sale s JOIN branch b ON b.id = s.branch_id
      WHERE ${local}::date = ANY(${[day, ...normal]}::date[]) ${f}
      GROUP BY 1, 2`;
    const heat = await this.prisma.$queryRaw<
      { dow: number; h: number; net: bigint }[]
    >`SELECT EXTRACT(ISODOW FROM ${local})::int AS dow, EXTRACT(HOUR FROM ${local})::int AS h,
        SUM(s.total_cents) AS net
      FROM sale s JOIN branch b ON b.id = s.branch_id
      WHERE ${local}::date BETWEEN ${addDays(day, -28)}::date AND ${addDays(day, -1)}::date ${f}
      GROUP BY 1, 2`;
    const wasteRows = await this.prisma.$queryRaw<
      { d: string; units: bigint; cost: bigint | null }[]
    >`SELECT to_char(w.occurred_at AT TIME ZONE b.timezone, 'YYYY-MM-DD') AS d,
        SUM(w.quantity) AS units, SUM(w.quantity * w.cost_cents) AS cost
      FROM stock_waste w JOIN branch b ON b.id = w.branch_id
      WHERE (w.occurred_at AT TIME ZONE b.timezone)::date = ANY(${dates}::date[])
        ${this.filter(scope, 'w.branch_id')}
      GROUP BY 1`;
    const madeRows = await this.prisma.$queryRaw<
      { d: string; units: bigint }[]
    >`
      SELECT to_char(p.occurred_at AT TIME ZONE b.timezone, 'YYYY-MM-DD') AS d,
        SUM(p.pieces) AS units
      FROM production_entry p JOIN branch b ON b.id = p.branch_id
      WHERE p.undone_at IS NULL
        AND (p.occurred_at AT TIME ZONE b.timezone)::date = ANY(${dates}::date[])
        ${this.filter(scope, 'p.branch_id')}
      GROUP BY 1`;

    const byDay = new Map(totals.map((t) => [t.d, t]));
    const waste = new Map(wasteRows.map((w) => [w.d, w]));
    const made = new Map(madeRows.map((m) => [m.d, n(m.units)]));
    const kpis = (d: string) => {
      const t = byDay.get(d);
      const tickets = n(t?.tickets_cut);
      const net = n(t?.net_cut);
      const units = n(waste.get(d)?.units);
      const produced = made.get(d) ?? 0;
      return {
        date: d,
        netCents: net,
        dayNetCents: n(t?.net),
        tickets,
        averageCents: tickets ? Math.round(net / tickets) : 0,
        wasteUnits: units,
        wasteCostCents: n(waste.get(d)?.cost),
        wastePermille: produced ? Math.round((units / produced) * 1000) : null,
      };
    };
    const now = kpis(day);
    const series = [...past].reverse().map(kpis).concat(now);
    const norm = normal.map(kpis);
    const avg = (f: (k: typeof now) => number) => Math.round(mean(norm.map(f)));
    const normalWaste = norm.filter((k) => k.wastePermille != null);
    const lastWeek = norm[0];
    // Where today will end if it keeps the normal pace from here on.
    const share = mean(
      norm.filter((k) => k.dayNetCents).map((k) => k.netCents / k.dayNetCents),
    );
    const projectedCents =
      share > 0 && now.netCents ? Math.round(now.netCents / share) : null;

    const cum = (d: string) => {
      const out = new Array<number>(24).fill(0);
      for (const h of hourly) if (h.d === d) out[n(h.h)] += n(h.net);
      for (let i = 1; i < 24; i++) out[i] += out[i - 1];
      return out;
    };
    const todayHours = cum(day).map((v, h) => (h * 60 <= cutoff ? v : null));
    const normalCurves = normal.map(cum);
    const normalHours = Array.from({ length: 24 }, (_, h) =>
      Math.round(mean(normalCurves.map((c) => c[h]))),
    );
    // The usual range: the weakest and strongest of the normal days that
    // sold anything, hour by hour; empty until there are two to compare.
    const withSales = normal.filter((d) => n(byDay.get(d)?.net) > 0);
    const salesCurves = withSales.map(cum);
    const band = (pick: (...v: number[]) => number) =>
      salesCurves.length < 2
        ? []
        : Array.from({ length: 24 }, (_, h) =>
            pick(...salesCurves.map((c) => c[h])),
          );

    // Products against a normal day, up to the same time.
    const lineDays = await this.days(scope, [day, ...normal]);
    const upTo = (d: string) => {
      const m = new Map<string, number>();
      for (const [v, x] of lineDays.get(d)) {
        const q = x.lines
          .filter((l) => l.minute <= cutoff)
          .reduce((a, l) => a + l.quantity, 0);
        m.set(v, q);
      }
      return m;
    };
    const todayQ = upTo(day);
    const normalQ = new Map<string, number>();
    for (const d of normal) {
      for (const [v, q] of upTo(d)) {
        normalQ.set(v, (normalQ.get(v) ?? 0) + q / NORMAL_WEEKS);
      }
    }
    const allIds = new Set([...todayQ.keys(), ...normalQ.keys()]);
    const names = await this.names([...allIds]);
    const moved = movers(
      todayQ,
      normalQ,
      new Map([...names].map(([k, v]) => [k, v.name])),
    );

    const production = await this.production(user, {
      date: day,
      branchId: q.branchId,
    });
    const short = await this.prisma.$queryRaw<
      { id: string; name: string; count: bigint; cents: bigint }[]
    >`SELECT st.id::text AS id, st.display_name AS name, COUNT(*) AS count,
        SUM(x.variance_cents) AS cents
      FROM cash_shift x JOIN branch b ON b.id = x.branch_id
      JOIN staff st ON st.id = COALESCE(x.closed_by_staff_id, x.opened_by_staff_id)
      WHERE x.variance_cents < 0
        AND (x.closed_at AT TIME ZONE b.timezone)::date BETWEEN ${addDays(day, -6)}::date AND ${day}::date
        ${this.filter(scope, 'x.branch_id')}
      GROUP BY 1, 2 HAVING COUNT(*) >= 2
      ORDER BY 3 DESC`;

    const alerts: Record<string, unknown>[] = [];
    for (const p of production.items
      .filter((x) => x.soldOutAt != null && x.lostPieces > 0)
      .sort((a, b) => b.lostCents - a.lostCents)
      .slice(0, 2)) {
      alerts.push({
        type: 'SOLD_OUT',
        severity: 'warning',
        variantId: p.variantId,
        name: p.name,
        time: p.soldOutAt,
        pieces: p.lostPieces,
        cents: p.lostCents,
      });
    }
    for (const s of short.slice(0, 2)) {
      alerts.push({
        type: 'SHORT_CASHIER',
        severity: 'danger',
        staffId: s.id,
        name: s.name,
        count: n(s.count),
        cents: -n(s.cents),
      });
    }
    for (const m of moved.down.slice(0, 1)) {
      alerts.push({ type: 'PRODUCT_DOWN', severity: 'warning', ...m });
    }
    if (
      now.wastePermille != null &&
      normalWaste.length &&
      now.wastePermille - avg((k) => k.wastePermille ?? 0) >= 20
    ) {
      alerts.push({
        type: 'WASTE_UP',
        severity: 'warning',
        permille: now.wastePermille,
        normalPermille: avg((k) => k.wastePermille ?? 0),
      });
    }
    if (production.orderTickets > 0) {
      const o = await this.orderPieces(scope, production.tomorrow);
      alerts.push({
        type: 'ORDERS_TOMORROW',
        severity: 'neutral',
        count: o.tickets,
        pieces: o.pieces,
        first: o.first,
      });
    }
    for (const m of moved.up.slice(0, 1)) {
      alerts.push({ type: 'PRODUCT_UP', severity: 'success', ...m });
    }

    return {
      date: day,
      until: cutoff >= 24 * 60 - 1 ? null : cut,
      compareDate: lastWeek.date,
      normalDates: normal,
      today: now,
      lastWeek,
      normal: {
        netCents: avg((k) => k.netCents),
        tickets: avg((k) => k.tickets),
        averageCents: avg((k) => k.averageCents),
        wastePermille: normalWaste.length
          ? Math.round(mean(normalWaste.map((k) => k.wastePermille!)))
          : null,
      },
      projectedCents,
      series: series.map((k) => ({
        date: k.date,
        netCents: k.netCents,
        tickets: k.tickets,
        averageCents: k.averageCents,
        wastePermille: k.wastePermille,
      })),
      hours: todayHours,
      normalHours,
      normalLowHours: band(Math.min),
      normalHighHours: band(Math.max),
      historyDays: withSales.length,
      heat: heat.map((h) => ({
        dow: n(h.dow),
        hour: n(h.h),
        netCents: Math.round(n(h.net) / 4),
      })),
      up: moved.up.slice(0, 3),
      down: moved.down.slice(0, 3),
      alerts,
    };
  }
}
