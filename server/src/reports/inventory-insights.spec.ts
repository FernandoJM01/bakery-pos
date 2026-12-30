import {
  dayList,
  difference,
  repeatMisses,
} from './inventory-insights.service';

const line = (
  variantId: string,
  expected: number,
  counted: number,
  occurredAt: string,
  branchName = 'Centro',
) => ({
  branchName,
  variantId,
  productName: variantId,
  variantName: 'Pieza',
  expected,
  counted,
  occurredAt,
});

describe('inventory insights', () => {
  it('lists every day of the period', () => {
    expect(dayList('2026-12-30', '2027-01-02')).toEqual([
      '2026-12-30',
      '2026-12-31',
      '2027-01-01',
      '2027-01-02',
    ]);
    expect(dayList('2026-12-20', '2026-12-20')).toEqual(['2026-12-20']);
  });

  it('a missing piece is a negative difference', () => {
    expect(difference({ expected: 10, counted: 7 })).toBe(-3);
  });

  it('flags what misses twice or more, the biggest net first', () => {
    const r = repeatMisses([
      line('bolillo', 60, 3, '2026-12-20T20:00:00Z'),
      line('bolillo', 50, 0, '2026-12-18T20:00:00Z'),
      line('bolillo', 40, 40, '2026-12-19T20:00:00Z'),
      line('concha', 18, 15, '2026-12-20T20:00:00Z'),
      line('concha', 10, 12, '2026-12-19T20:00:00Z'),
      line('oreja', 9, 8, '2026-12-19T20:00:00Z'),
      line('bolillo', 5, 4, '2026-12-19T20:00:00Z', 'Norte'),
    ]);
    expect(r.map((x) => x.variantId)).toEqual(['bolillo', 'concha']);
    expect(r[0]).toMatchObject({ counts: 3, misses: 2, netUnits: -107 });
    expect(r[0].pattern).toEqual([-1, 0, -1]);
    expect(r[1].pattern).toEqual([1, -1]);
  });
});

describe('merma and conteos exports', () => {
  // eslint-disable-next-line @typescript-eslint/no-require-imports
  const x = require('./reports-export') as typeof import('./reports-export');

  it('prints instants in the business time zone', () => {
    expect(
      x.localStamp('2026-12-21T03:10:00.000Z', 'America/Mexico_City'),
    ).toBe('20/12/2026 21:10');
  });

  it('waste rows read in Spanish and end with the totals', () => {
    const t = x.wasteTable(
      {
        items: [
          {
            occurredAt: '2026-12-20T20:00:00.000Z',
            branchName: 'Centro',
            productName: 'Concha',
            variantName: 'Pieza',
            reason: 'UNSOLD',
            quantity: 4,
            costCents: 2800,
            staffName: 'Ana',
          },
          {
            occurredAt: '2026-12-20T21:00:00.000Z',
            branchName: 'Centro',
            productName: 'Bolillo',
            variantName: 'Pieza',
            reason: 'BURNT',
            quantity: 2,
            costCents: null,
            staffName: 'Beto',
          },
        ],
      } as never,
      'America/Mexico_City',
    );
    expect(t.rows[0][4]).toBe('No se vendió');
    expect(t.rows[1][6]).toBeNull();
    expect(t.rows[2]).toEqual(['Total', '', '', '', '', 6, 28, '']);
    expect(t.totals).toBe(true);
  });
});
