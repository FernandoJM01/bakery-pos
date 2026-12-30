import type { CashSettings, Prisma } from '@prisma/client';

/**
 * Caja sin PIN (Fernando, 30 Dec 2026): what a cashier may do at the till
 * without a manager's PIN, and the merma limits, all in one place. The
 * tills get these when they sync and count the limit themselves offline;
 * the server counts again and flags, never rejects, what it finds outside.
 */
export interface CashRules {
  /** Meter dinero without a PIN (a reason is still required). */
  cashInNoPin: boolean;
  /** Salidas without a PIN, per shift, until they add up to this. */
  cashOutNoPinLimitCents: number;
  /** Retiro a caja fuerte without a PIN; it does not count in the limit. */
  safeDropNoPin: boolean;
  /** Depósito al banco without a PIN; it does not count in the limit. */
  bankDropNoPin: boolean;
  /** Over the limit with no manager there: save as «Urgente». */
  allowUrgent: boolean;
  /** Merma over this many pieces needs a PIN. */
  mermaPieceLimit: number;
  /** Merma worth more than this needs a PIN. */
  mermaValueLimitCents: number;
}

export const DEFAULT_CASH_RULES: CashRules = {
  cashInNoPin: true,
  cashOutNoPinLimitCents: 100_000,
  safeDropNoPin: true,
  bankDropNoPin: true,
  allowUrgent: true,
  mermaPieceLimit: 20,
  mermaValueLimitCents: 20_000,
};

export function rulesOf(row: CashSettings | null): CashRules {
  if (!row) return { ...DEFAULT_CASH_RULES };
  return {
    cashInNoPin: row.cashInNoPin,
    cashOutNoPinLimitCents: row.cashOutNoPinLimitCents,
    safeDropNoPin: row.safeDropNoPin,
    bankDropNoPin: row.bankDropNoPin,
    allowUrgent: row.allowUrgent,
    mermaPieceLimit: row.mermaPieceLimit,
    mermaValueLimitCents: row.mermaValueLimitCents,
  };
}

export async function loadCashRules(
  db: Pick<Prisma.TransactionClient, 'cashSettings'>,
): Promise<CashRules> {
  return rulesOf(
    await db.cashSettings.findUnique({ where: { id: 'default' } }),
  );
}

/**
 * Retiro a caja fuerte and Depósito al banco: the money stays the
 * business's, so they never count in the no-PIN limit. Each has its own
 * toggle; when it is off the drop needs a PIN (or Urgente).
 */
export function isDrop(reason: string): boolean {
  return reason === 'SAFE_DROP' || reason === 'BANK_DROP';
}

/** A drop the owner lets the cashier make without a PIN. */
export function dropAllowed(reason: string, rules: CashRules): boolean {
  return (
    (reason === 'SAFE_DROP' && rules.safeDropNoPin) ||
    (reason === 'BANK_DROP' && rules.bankDropNoPin)
  );
}

export interface NoPinMove {
  kind: 'IN' | 'OUT';
  reason: string;
  amountCents: number;
  urgent: boolean;
}

/**
 * What the no-PIN salidas of a shift add up to against the limit: the
 * ones that count (not urgent, not a drop the owner let through).
 */
export function usedOfLimit(earlier: NoPinMove[]): number {
  return earlier
    .filter((m) => m.kind === 'OUT' && !m.urgent && !isDrop(m.reason))
    .reduce((a, m) => a + m.amountCents, 0);
}

/**
 * Whether a no-PIN movement is outside the owner's rules as the server
 * has them now: a toggle that is off, or over the limit without Urgente.
 * The record is kept either way; this only puts it first for review.
 */
export function outsideRules(
  move: NoPinMove,
  earlier: NoPinMove[],
  rules: CashRules,
): boolean {
  if (move.kind === 'IN') return !rules.cashInNoPin;
  if (isDrop(move.reason) && dropAllowed(move.reason, rules)) return false;
  if (move.urgent) return !rules.allowUrgent;
  if (isDrop(move.reason)) return true;
  return usedOfLimit(earlier) + move.amountCents > rules.cashOutNoPinLimitCents;
}
