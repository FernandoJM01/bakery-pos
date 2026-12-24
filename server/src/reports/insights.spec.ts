import {
  addDays,
  cumulativeByHour,
  lostAfter,
  movers,
  pctChange,
  sameWeekdays,
  soldOutMinute,
  suggest,
} from './insights';

describe('M28 insights', () => {
  it('a normal day is the same weekday of the weeks before', () => {
    expect(sameWeekdays('2026-12-15', 4)).toEqual([
      '2026-12-08',
      '2026-12-01',
      '2026-11-24',
      '2026-11-17',
    ]);
    expect(addDays('2026-12-31', 1)).toBe('2027-01-01');
  });

  it('it ran out when the sales reached what was made', () => {
    const sales = [
      { minute: 600, quantity: 150 },
      { minute: 1090, quantity: 250 },
      { minute: 700, quantity: 10 },
    ];
    expect(soldOutMinute(400, sales)).toBe(1090);
    expect(soldOutMinute(500, sales)).toBeNull();
    expect(soldOutMinute(0, sales)).toBeNull();
  });

  it('tomorrow is the normal sales, a bit more if it kept running out, and the pedidos', () => {
    const s = suggest(
      [
        { date: 'a', produced: 380, sold: 380, soldOut: true },
        { date: 'b', produced: 380, sold: 372, soldOut: false },
        { date: 'c', produced: 360, sold: 360, soldOut: true },
        { date: 'd', produced: 360, sold: 360, soldOut: true },
        { date: 'e', produced: 0, sold: 0, soldOut: false },
      ],
      35,
    );
    expect(s).toEqual({
      averageSold: 368,
      soldOutDays: 3,
      soldOutExtra: 37,
      orderPieces: 35,
      suggested: 440,
    });
    expect(suggest([], 0).suggested).toBe(0);
  });

  it('what was lost is what normal days sold after that time', () => {
    const day = (after: number) => [
      { minute: 600, quantity: 300 },
      { minute: 1100, quantity: after },
    ];
    expect(lostAfter(1090, [day(60), day(40)])).toBe(50);
    expect(lostAfter(1090, [])).toBe(0);
  });

  it('movers leave out small products and small changes', () => {
    const r = movers(
      new Map([
        ['a', 78],
        ['b', 84],
        ['c', 5],
        ['d', 100],
      ]),
      new Map([
        ['a', 53],
        ['b', 122],
        ['c', 8],
        ['d', 95],
      ]),
      new Map([
        ['a', 'Pan de muerto'],
        ['b', 'Concha'],
      ]),
    );
    expect(r.up.map((m) => [m.name, m.pct])).toEqual([['Pan de muerto', 47]]);
    expect(r.down.map((m) => [m.name, m.pct])).toEqual([['Concha', -31]]);
    expect(pctChange(1, 0)).toBeNull();
  });

  it('adds sales up by hour', () => {
    const c = cumulativeByHour([
      { minute: 7 * 60 + 5, quantity: 3 },
      { minute: 9 * 60, quantity: 2 },
    ]);
    expect(c[6]).toBe(0);
    expect(c[7]).toBe(3);
    expect(c[8]).toBe(3);
    expect(c[23]).toBe(5);
  });
});
