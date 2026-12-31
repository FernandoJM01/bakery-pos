import { BadRequestException, Injectable } from '@nestjs/common';
import { ClockService } from '../common/clock.service';
import { PrismaService } from '../prisma/prisma.service';

/** A tutorial's name: "web.welcome", "web.stock", "till.sale". */
export const TUTORIAL_KEY = /^[a-z][a-z0-9-]{0,19}(\.[a-z0-9-]{1,20}){1,2}$/;
const MAX_KEYS = 200;

/**
 * First-time help (M31): which tutorials each person has seen, so each
 * one shows once, on any tablet or browser.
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

  /**
   * Who has seen tutorial [key] and when, by staff id (for the owner's
   * Empleados page: who has seen the «Novedades»).
   */
  async staffSeen(key: string): Promise<Record<string, string>> {
    if (!TUTORIAL_KEY.test(key)) {
      throw new BadRequestException({
        code: 'VALIDATION_ERROR',
        message: 'Unknown tutorial',
      });
    }
    const staff = await this.prisma.staff.findMany({
      select: { id: true, tutorials: true },
    });
    const out: Record<string, string> = {};
    for (const s of staff) {
      const at = OnboardingService.seenOf(s.tutorials)[key];
      if (at) out[s.id] = at;
    }
    return out;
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
}
