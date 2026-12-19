/**
 * The arithmetic behind ¿Cómo vamos? and Producción vs venta (M28), kept
 * apart from the queries so it can be tested on its own.
 */

/** How many earlier same weekdays a "normal day" is the average of. */
export const NORMAL_WEEKS = 4;

/** A sold-out in this many of the normal days adds [SOLD_OUT_BUMP]. */
export const SOLD_OUT_DAYS = 2;
export const SOLD_OUT_BUMP = 0.1;

/** Movers: only products a normal day sells at least this many of. */
export const MOVER_MIN = 10;
export const MOVER_PCT = 20;

/** The same weekday [weeks] times before [date] (YYYY-MM-DD), newest first. */
export function sameWeekdays(date: string, weeks: number): string[] {
  const d = new Date(`${date}T12:00:00Z`);
  return Array.from({ length: weeks }, (_, i) => {
    const x = new Date(d);
    x.setUTCDate(d.getUTCDate() - 7 * (i + 1));
    return x.toISOString().slice(0, 10);
  });
}

export function addDays(date: string, days: number): string {
  const d = new Date(`${date}T12:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
}

export const mean = (xs: number[]) =>
  xs.length ? xs.reduce((a, b) => a + b, 0) / xs.length : 0;

/** Percent change of [now] against [normal]; null with no normal. */
export function pctChange(now: number, normal: number): number | null {
  if (!normal) return null;
  return Math.round(((now - normal) / normal) * 100);
}

/** A sale of fresh pieces at a minute of the local day. */
export interface Tick {
  minute: number;
  quantity: number;
}

/**
 * When the pieces made ran out: the minute the fresh sales reached what was
 * made, or null if they never did.
 */
export function soldOutMinute(produced: number, sales: Tick[]): number | null {
  if (produced <= 0) return null;
  let sold = 0;
  for (const s of [...sales].sort((a, b) => a.minute - b.minute)) {
    sold += s.quantity;
    if (sold >= produced) return s.minute;
  }
  return null;
}

/** Pieces sold at each hour 0–23, added up. */
export function cumulativeByHour(sales: Tick[]): number[] {
  const out = new Array<number>(24).fill(0);
  for (const s of sales) out[Math.floor(s.minute / 60)] += s.quantity;
  for (let h = 1; h < 24; h++) out[h] += out[h - 1];
  return out;
}

/** One earlier same weekday of a product. */
export interface PastDay {
  date: string;
  produced: number;
  /** Fresh pieces sold over the counter (not pedidos). */
  sold: number;
  soldOut: boolean;
}

export interface Suggestion {
  averageSold: number;
  soldOutDays: number;
  soldOutExtra: number;
  orderPieces: number;
  suggested: number;
}

/**
 * How many to make: what the normal days sold over the counter, a little
 * more when it kept running out, and the pedidos already promised.
 */
export function suggest(days: PastDay[], orderPieces: number): Suggestion {
  const seen = days.filter((d) => d.produced > 0 || d.sold > 0);
  const averageSold = Math.round(mean(seen.map((d) => d.sold)));
  const soldOutDays = seen.filter((d) => d.soldOut).length;
  const soldOutExtra =
    soldOutDays >= SOLD_OUT_DAYS ? Math.round(averageSold * SOLD_OUT_BUMP) : 0;
  return {
    averageSold,
    soldOutDays,
    soldOutExtra,
    orderPieces,
    suggested: averageSold + soldOutExtra + orderPieces,
  };
}

/**
 * Sales missed after running out: what the normal days sold after that
 * minute, on average.
 */
export function lostAfter(minute: number, normalDays: Tick[][]): number {
  if (!normalDays.length) return 0;
  return Math.round(
    mean(
      normalDays.map((d) =>
        d.filter((s) => s.minute > minute).reduce((a, s) => a + s.quantity, 0),
      ),
    ),
  );
}

export interface Mover {
  variantId: string;
  name: string;
  quantity: number;
  normal: number;
  pct: number;
}

/** Products selling clearly more or less than on a normal day. */
export function movers(
  today: Map<string, number>,
  normal: Map<string, number>,
  names: Map<string, string>,
): { up: Mover[]; down: Mover[] } {
  const all: Mover[] = [];
  for (const [id, avg] of normal) {
    if (avg < MOVER_MIN) continue;
    const q = today.get(id) ?? 0;
    const pct = pctChange(q, avg)!;
    if (Math.abs(pct) < MOVER_PCT) continue;
    all.push({
      variantId: id,
      name: names.get(id) ?? '',
      quantity: q,
      normal: Math.round(avg),
      pct,
    });
  }
  return {
    up: all.filter((m) => m.pct > 0).sort((a, b) => b.pct - a.pct),
    down: all.filter((m) => m.pct < 0).sort((a, b) => a.pct - b.pct),
  };
}

export const hhmm = (minute: number) =>
  `${String(Math.floor(minute / 60)).padStart(2, '0')}:${String(minute % 60).padStart(2, '0')}`;
