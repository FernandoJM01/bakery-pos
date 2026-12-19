import { OrderKind, OrderStatus } from '@prisma/client';
import { orderFacts } from './orders.service';

const day = (d: string) => new Date(`${d}T00:00:00Z`);

// Friday 18 Dec 2026.
const TODAY = '2026-12-18';

function order(
  id: string,
  over: Partial<Parameters<typeof orderFacts>[0][number]> = {},
): Parameters<typeof orderFacts>[0][number] {
  return {
    id,
    customerId: 'c1',
    branchId: 'b1',
    kind: OrderKind.STANDING,
    weekdays: 0b0011111, // Monday to Friday
    startDate: day('2026-12-01'),
    endDate: null,
    pickupTime: '07:00',
    missedRule: 'CHARGE',
    status: OrderStatus.ACTIVE,
    pausedFrom: null,
    pausedUntil: null,
    note: null,
    createdByStaffId: 's1',
    createdAt: day('2026-12-01'),
    updatedAt: day('2026-12-01'),
    skips: [],
    lines: [
      // 10 × $3.00 and 2 × $9.50 = $49.00 a day
      {
        orderId: id,
        variantId: 'v1',
        quantity: 10,
        variant: { priceCents: 300 },
      },
      {
        orderId: id,
        variantId: 'v2',
        quantity: 2,
        variant: { priceCents: 950 },
      },
    ],
    ...over,
  };
}

describe('orderFacts (M28 Pedidos)', () => {
  it('a weekday order: its days, a week of it, and today as next pickup', () => {
    const f = orderFacts([order('o1')], TODAY, new Set());
    expect(f.orderState).toBe('ACTIVE');
    expect(f.standingWeekdays).toBe(0b0011111);
    expect(f.weeklyCents).toBe(4900 * 5);
    expect(f.nextPickup).toEqual({ date: TODAY, time: '07:00' });
  });

  it('once today is picked up, the next pickup is Monday', () => {
    const f = orderFacts([order('o1')], TODAY, new Set(['o1']));
    expect(f.nextPickup).toEqual({ date: '2026-12-21', time: '07:00' });
  });

  it('the earliest of several orders wins; a pre-order counts no week', () => {
    const f = orderFacts(
      [
        order('o1', { pickupTime: '08:30' }),
        order('o2', {
          kind: OrderKind.ONE_OFF,
          weekdays: 0,
          startDate: day(TODAY),
          pickupTime: '06:00',
        }),
      ],
      TODAY,
      new Set(),
    );
    expect(f.nextPickup).toEqual({ date: TODAY, time: '06:00' });
    expect(f.weeklyCents).toBe(4900 * 5);
  });

  it('all paused: PAUSED with its end, no week, next pickup after it', () => {
    const f = orderFacts(
      [
        order('o1', {
          status: OrderStatus.PAUSED,
          pausedFrom: day('2026-12-15'),
          pausedUntil: day('2027-01-06'),
        }),
      ],
      TODAY,
      new Set(),
    );
    expect(f.orderState).toBe('PAUSED');
    expect(f.pausedUntil).toBe('2027-01-06');
    expect(f.weeklyCents).toBe(0);
    expect(f.nextPickup?.date).toBe('2027-01-07');
  });

  it('no orders: NONE', () => {
    expect(orderFacts([], TODAY, new Set()).orderState).toBe('NONE');
  });
});
