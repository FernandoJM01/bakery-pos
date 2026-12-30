import {
  DEFAULT_CASH_RULES,
  NoPinMove,
  outsideRules,
  usedOfLimit,
} from './cash-rules';

const out = (amountCents: number, extra: Partial<NoPinMove> = {}) => ({
  kind: 'OUT' as const,
  reason: 'PURCHASE',
  amountCents,
  urgent: false,
  ...extra,
});

describe('Caja sin PIN rules', () => {
  const rules = DEFAULT_CASH_RULES;

  it('counts only salidas that are not drops and not urgent', () => {
    expect(
      usedOfLimit([
        out(30000),
        out(20000, { reason: 'SAFE_DROP' }),
        out(20000, { reason: 'BANK_DROP' }),
        out(50000, { urgent: true }),
        {
          kind: 'IN',
          reason: 'CHANGE_FUND',
          amountCents: 90000,
          urgent: false,
        },
      ]),
    ).toBe(30000);
  });

  it('allows up to the limit, exactly; one centavo over is outside', () => {
    expect(outsideRules(out(40000), [out(60000)], rules)).toBe(false);
    expect(outsideRules(out(40001), [out(60000)], rules)).toBe(true);
  });

  it('lets drops through while their toggle is on, whatever the amount', () => {
    const drop = out(900000, { reason: 'SAFE_DROP' });
    expect(outsideRules(drop, [out(100000)], rules)).toBe(false);
    expect(outsideRules(drop, [], { ...rules, safeDropNoPin: false })).toBe(
      true,
    );
    expect(
      outsideRules({ ...drop, urgent: true }, [], {
        ...rules,
        safeDropNoPin: false,
      }),
    ).toBe(false);
  });

  it('accepts Urgente only while the owner allows it', () => {
    const urgent = out(500000, { urgent: true });
    expect(outsideRules(urgent, [], rules)).toBe(false);
    expect(outsideRules(urgent, [], { ...rules, allowUrgent: false })).toBe(
      true,
    );
  });

  it('flags an entrada when Meter sin PIN is off', () => {
    const cashIn = {
      kind: 'IN' as const,
      reason: 'OTHER',
      amountCents: 1,
      urgent: false,
    };
    expect(outsideRules(cashIn, [], rules)).toBe(false);
    expect(outsideRules(cashIn, [], { ...rules, cashInNoPin: false })).toBe(
      true,
    );
  });

  it('a limit of 0 turns no-PIN salidas off', () => {
    expect(
      outsideRules(out(1), [], { ...rules, cashOutNoPinLimitCents: 0 }),
    ).toBe(true);
  });
});
