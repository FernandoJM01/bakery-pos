import { BadRequestException } from '@nestjs/common';
import type { ClockService } from '../common/clock.service';
import type { PrismaService } from '../prisma/prisma.service';
import { OnboardingService, TUTORIAL_KEY } from './onboarding.service';

function fake() {
  let tutorials: unknown = {};
  const prisma = {
    staff: {
      findUnique: jest.fn(() => Promise.resolve({ tutorials })),
      update: jest.fn(({ data }: { data: { tutorials: unknown } }) => {
        tutorials = data.tutorials;
        return Promise.resolve();
      }),
    },
  } as unknown as PrismaService;
  const clock = {
    now: () => new Date('2026-12-22T12:00:00Z'),
  } as unknown as ClockService;
  return new OnboardingService(prisma, clock);
}

describe('tutorials (M31)', () => {
  it('accepts only tutorial names', () => {
    expect(TUTORIAL_KEY.test('web.welcome')).toBe(true);
    expect(TUTORIAL_KEY.test('till.sale.cashier')).toBe(true);
    expect(TUTORIAL_KEY.test('Web.welcome')).toBe(false);
    expect(TUTORIAL_KEY.test('welcome')).toBe(false);
    expect(TUTORIAL_KEY.test('a.b.c.d')).toBe(false);
    expect(TUTORIAL_KEY.test('__proto__.x')).toBe(false);
  });

  it('remembers what each person saw, once, and can show it again', async () => {
    const svc = fake();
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
});
