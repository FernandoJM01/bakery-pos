import { BadRequestException, Injectable } from '@nestjs/common';
import { ClockService } from '../common/clock.service';
import { PrismaService } from '../prisma/prisma.service';

/** A tutorial's name: "web.welcome", "till.sale", "setup.printer". */
export const TUTORIAL_KEY = /^[a-z][a-z0-9-]{0,19}(\.[a-z0-9-]{1,20}){1,2}$/;
const MAX_KEYS = 200;

/** Steps of "Pon en marcha tu panadería", in the order they are shown. */
export const SETUP_STEPS = [
  'business',
  'branches',
  'products',
  'costs',
  'staff',
  'device',
  'printer',
  'kiosk',
] as const;
export type SetupStep = (typeof SETUP_STEPS)[number];

/** Steps the server can't see (they happen on the tablet): ticked by hand. */
export const MANUAL_STEPS: SetupStep[] = ['printer', 'kiosk'];

export interface SetupStatus {
  steps: { key: SetupStep; done: boolean; missing?: number }[];
  /** Of [staff] people who use the tablet, how many did its tour. */
  trained: number;
  staff: number;
}

/**
 * First-time help (M31): which tutorials each person has seen, so each
 * one shows once, on any tablet or browser; and how far the bakery is in
 * getting set up, read from what is already there.
 */
@Injectable()
export class OnboardingService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ClockService,
  ) {}

  private static seenOf(value: unknown): Record<string, string> {
    if (!value || typeof value !== 'object' || Array.isArray(value)) return {};
    const out: Record<string, string> = {};
    for (const [k, v] of Object.entries(value as Record<string, unknown>)) {
      if (typeof v === 'string') out[k] = v;
    }
    return out;
  }

  async seen(staffId: string): Promise<Record<string, string>> {
    const s = await this.prisma.staff.findUnique({
      where: { id: staffId },
      select: { tutorials: true },
    });
    return OnboardingService.seenOf(s?.tutorials);
  }

  /** Marks [key] seen (or, with `seen: false`, shows it again). */
  async mark(
    staffId: string,
    key: string,
    seen: boolean,
  ): Promise<Record<string, string>> {
    if (!TUTORIAL_KEY.test(key)) {
      throw new BadRequestException({
        code: 'VALIDATION_ERROR',
        message: 'Unknown tutorial',
      });
    }
    const all = await this.seen(staffId);
    if (seen) {
      all[key] ??= this.clock.now().toISOString();
    } else {
      delete all[key];
    }
    if (Object.keys(all).length > MAX_KEYS) {
      throw new BadRequestException({
        code: 'VALIDATION_ERROR',
        message: 'Too many tutorials',
      });
    }
    await this.prisma.staff.update({
      where: { id: staffId },
      data: { tutorials: all },
    });
    return all;
  }

  async setup(staffId: string): Promise<SetupStatus> {
    const [receipt, branches, priced, noCost, staff, devices, seen] =
      await Promise.all([
        this.prisma.receiptSettings.findUnique({
          where: { id: 'default' },
          select: { tradeName: true, logo: true },
        }),
        this.prisma.branch.findMany({
          where: { isActive: true },
          select: { address: true },
        }),
        this.prisma.productVariant.count({
          where: { isActive: true, priceCents: { gt: 0 } },
        }),
        this.prisma.productVariant.count({
          where: { isActive: true, costCents: null },
        }),
        this.prisma.staff.findMany({
          where: { isActive: true },
          select: { role: true, tutorials: true },
        }),
        this.prisma.device.count({ where: { status: 'ACTIVE' } }),
        this.seen(staffId),
      ]);
    const noAddress = branches.filter((b) => !b.address?.trim()).length;
    const done: Record<SetupStep, boolean> = {
      business:
        !!receipt?.tradeName.trim() &&
        receipt.logo !== null &&
        receipt.logo !== undefined,
      branches: branches.length > 0 && noAddress === 0,
      products: priced > 0,
      costs: priced > 0 && noCost === 0,
      staff: staff.length > 1,
      device: devices > 0,
      printer: !!seen['setup.printer'],
      kiosk: !!seen['setup.kiosk'],
    };
    const missing: Partial<Record<SetupStep, number>> = {
      branches: noAddress,
      costs: noCost,
    };
    const tablet = staff.filter((p) => p.role !== 'OWNER');
    const trained = tablet.filter((p) =>
      Object.keys(OnboardingService.seenOf(p.tutorials)).some((k) =>
        k.startsWith('till.'),
      ),
    ).length;
    return {
      trained,
      staff: tablet.length,
      steps: SETUP_STEPS.map((key) => ({
        key,
        done: done[key],
        ...(missing[key] ? { missing: missing[key] } : {}),
      })),
    };
  }
}
