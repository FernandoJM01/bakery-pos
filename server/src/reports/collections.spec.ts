import { agingBuckets, debtSince } from './reports.service';

const d = (day: number) => new Date(Date.UTC(2026, 11, day));

describe('cobranza (M28)', () => {
  it('a debt counts from when the balance last went below zero', () => {
    const since = debtSince([
      { customerId: 'a', amountCents: 10000, occurredAt: d(1) },
      { customerId: 'a', amountCents: -15000, occurredAt: d(3) },
      { customerId: 'a', amountCents: 6000, occurredAt: d(5) },
      { customerId: 'a', amountCents: -8000, occurredAt: d(10) },
      { customerId: 'b', amountCents: -5000, occurredAt: d(2) },
      { customerId: 'b', amountCents: -1000, occurredAt: d(9) },
    ]);
    // a: owed from the 3rd, paid up on the 5th, owes again from the 10th.
    expect(since.get('a')).toEqual(d(10));
    // b: owes since the 2nd; a second charge doesn't restart it.
    expect(since.get('b')).toEqual(d(2));
  });

  it('nobody who is paid up is listed', () => {
    const since = debtSince([
      { customerId: 'a', amountCents: -5000, occurredAt: d(1) },
      { customerId: 'a', amountCents: 5000, occurredAt: d(2) },
    ]);
    expect(since.has('a')).toBe(false);
  });

  it('buckets what is owed by its age', () => {
    const b = agingBuckets([
      { balanceCents: -1000, debtDays: 0 },
      { balanceCents: -2000, debtDays: 7 },
      { balanceCents: -3000, debtDays: 8 },
      { balanceCents: -4000, debtDays: 45 },
      { balanceCents: -5000, debtDays: 200 },
    ]);
    expect(b).toEqual([
      { bucket: '0-7', cents: 3000, count: 2 },
      { bucket: '8-30', cents: 3000, count: 1 },
      { bucket: '31-60', cents: 4000, count: 1 },
      { bucket: '61+', cents: 5000, count: 1 },
    ]);
  });
});
