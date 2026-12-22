import { BadRequestException } from '@nestjs/common';
import type { ClockService } from '../common/clock.service';
import type { PrismaService } from '../prisma/prisma.service';
import { OnboardingService, TUTORIAL_KEY } from './onboarding.service';

function fake(over: Partial<Record<string, unknown>> = {}) {
  let tutorials: unknown = {};
  const counts = { priced: 61, noCost: 3, staff: 4, devices: 1 };
  const prisma = {
    staff: {
      findUnique: jest.fn(() => Promise.resolve({ tutorials })),
      update: jest.fn(({ data }: { data: { tutorials: unknown } }) => {
        tutorials = data.tutorials;
        return Promise.resolve();
      }),
      findMany: jest.fn(() =>
        Promise.resolve(
          Array.from({ length: counts.staff }, (_, i) => ({
            role: i === 0 ? 'OWNER' : 'CASHIER',
            tutorials: i === 1 ? { 'till.sale': 'x' } : {},
          })),
        ),
      ),
    },
    receiptSettings: {
      findUnique: jest.fn(() =>
        Promise.resolve({
          tradeName: 'Los Bisquets',
          logo: { width: 1 },
        }),
      ),
    },
    branch: {
      findMany: jest.fn(() =>
        Promise.resolve([{ address: 'Centro 1' }, { address: '' }]),
      ),
    },
    productVariant: {
      count: jest.fn(({ where }: { where: Record<string, unknown> }) =>
        Promise.resolve('costCents' in where ? counts.noCost : counts.priced),
      ),
    },
    device: { count: jest.fn(() => Promise.resolve(counts.devices)) },
    ...over,
  } as unknown as PrismaService;
  const clock = {
    now: () => new Date('2026-12-22T12:00:00Z'),
  } as unknown as ClockService;
  return { svc: new OnboardingService(prisma, clock), counts };
}

describe('tutorials (M31)', () => {
  it('accepts only tutorial names', () => {
    expect(TUTORIAL_KEY.test('web.welcome')).toBe(true);
    expect(TUTORIAL_KEY.test('till.sale.cashier')).toBe(true);
    expect(TUTORIAL_KEY.test('setup.printer')).toBe(true);
    expect(TUTORIAL_KEY.test('Web.welcome')).toBe(false);
    expect(TUTORIAL_KEY.test('welcome')).toBe(false);
    expect(TUTORIAL_KEY.test('a.b.c.d')).toBe(false);
    expect(TUTORIAL_KEY.test('__proto__.x')).toBe(false);
  });

  it('remembers what each person saw, once, and can show it again', async () => {
    const { svc } = fake();
    expect(await svc.seen('s1')).toEqual({});
    await svc.mark('s1', 'web.welcome', true);
    const first = await svc.seen('s1');
    expect(first).toEqual({ 'web.welcome': '2026-12-22T12:00:00.000Z' });
    await svc.mark('s1', 'web.welcome', true);
    expect(await svc.seen('s1')).toEqual(first);
    await svc.mark('s1', 'web.welcome', false);
    expect(await svc.seen('s1')).toEqual({});
    await expect(svc.mark('s1', 'bad key', true)).rejects.toBeInstanceOf(
      BadRequestException,
    );
  });

  it('reads the setup steps from what is already there', async () => {
    const { svc, counts } = fake();
    await svc.mark('s1', 'setup.printer', true);
    let s = await svc.setup('s1');
    const by = Object.fromEntries(s.steps.map((x) => [x.key, x]));
    expect(s.steps.map((x) => x.key)).toEqual([
      'business',
      'branches',
      'products',
      'costs',
      'staff',
      'device',
      'printer',
      'kiosk',
    ]);
    expect(by.business.done).toBe(true);
    expect(by.branches).toEqual({ key: 'branches', done: false, missing: 1 });
    expect(by.products.done).toBe(true);
    expect(by.costs).toEqual({ key: 'costs', done: false, missing: 3 });
    expect(by.staff.done).toBe(true);
    expect(by.device.done).toBe(true);
    expect(by.printer.done).toBe(true);
    expect(by.kiosk.done).toBe(false);
    expect(s.trained).toBe(1);
    expect(s.staff).toBe(3);

    counts.noCost = 0;
    counts.staff = 1;
    s = await svc.setup('s1');
    const again = Object.fromEntries(s.steps.map((x) => [x.key, x]));
    expect(again.costs).toEqual({ key: 'costs', done: true });
    expect(again.staff.done).toBe(false);
  });
});
