import { Injectable } from '@nestjs/common';
import { DeviceStatus } from '@prisma/client';
import { ClockService } from '../common/clock.service';
import { PrismaService } from '../prisma/prisma.service';

/** A till that answered within this long is online. */
export const ONLINE_MS = 10 * 60_000;

/** A till silent this long while its branch is open needs a look. */
export const LATE_MS = 60 * 60_000;

export type TillHealth = 'ONLINE' | 'LATE' | 'OFFLINE' | 'NEVER';

/** How a till is doing from when it last talked to the server. */
export function tillHealth(lastSeenAt: Date | null, now: Date): TillHealth {
  if (!lastSeenAt) return 'NEVER';
  const gone = now.getTime() - lastSeenAt.getTime();
  if (gone <= ONLINE_MS) return 'ONLINE';
  if (gone <= LATE_MS) return 'LATE';
  return 'OFFLINE';
}

/**
 * Sincronización at a glance (M29): each active till, when it last talked
 * and last sent records, what it still had to send, and what came in over
 * the last 24 hours by kind and by hour.
 */
@Injectable()
export class SyncOverviewService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ClockService,
  ) {}

  async overview() {
    const now = this.clock.now();
    const since = new Date(now.getTime() - 24 * 3_600_000);
    const [devices, lastPush, byType, byHour, open, resolved] =
      await Promise.all([
        this.prisma.device.findMany({
          where: { status: DeviceStatus.ACTIVE },
          include: { branch: { select: { name: true, code: true } } },
        }),
        this.prisma.syncInbox.groupBy({
          by: ['deviceId'],
          _max: { receivedAt: true },
        }),
        this.prisma.syncInbox.groupBy({
          by: ['type', 'status'],
          where: { receivedAt: { gte: since } },
          _count: { _all: true },
        }),
        this.prisma.$queryRaw<{ hour: Date; count: number }[]>`
          SELECT date_trunc('hour', received_at) AS hour, COUNT(*)::int AS count
          FROM sync_inbox WHERE received_at >= ${since}
          GROUP BY 1 ORDER BY 1`,
        this.prisma.syncQuarantine.count({ where: { resolvedAt: null } }),
        this.prisma.syncQuarantine.count({
          where: { resolvedAt: { not: null } },
        }),
      ]);
    const pushed = new Map(
      lastPush.map((p) => [p.deviceId, p._max.receivedAt]),
    );
    const tills = devices
      .sort(
        (a, b) =>
          a.branch.code.localeCompare(b.branch.code) ||
          a.name.localeCompare(b.name),
      )
      .map((d) => ({
        deviceId: d.id,
        name: d.name,
        type: d.type,
        branchId: d.branchId,
        branchName: d.branch.name,
        health: tillHealth(d.lastSeenAt, now),
        lastSeenAt: d.lastSeenAt?.toISOString() ?? null,
        lastPushAt: pushed.get(d.id)?.toISOString() ?? null,
        pendingRecords: d.pendingRecords,
        pendingReportedAt: d.pendingReportedAt?.toISOString() ?? null,
      }));
    const types = new Map<string, { applied: number; quarantined: number }>();
    for (const r of byType) {
      const t = types.get(r.type) ?? { applied: 0, quarantined: 0 };
      if (r.status === 'APPLIED') t.applied += r._count._all;
      else t.quarantined += r._count._all;
      types.set(r.type, t);
    }
    return {
      at: now.toISOString(),
      tills,
      last24h: {
        byType: [...types.entries()]
          .map(([type, c]) => ({ type, ...c }))
          .sort((a, b) => b.applied - a.applied),
        byHour: byHour.map((h) => ({
          hour: h.hour.toISOString(),
          count: h.count,
        })),
      },
      quarantine: { open, resolved },
    };
  }
}
