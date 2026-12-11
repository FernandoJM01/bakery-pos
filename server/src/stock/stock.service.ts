import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  OnApplicationBootstrap,
  OnApplicationShutdown,
} from '@nestjs/common';
import { Device, Prisma, StockEventKind, TransferStatus } from '@prisma/client';
import { v7 as uuidv7 } from 'uuid';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { ClockService } from '../common/clock.service';
import { localDay } from '../common/local-day';
import { PrismaService } from '../prisma/prisma.service';
import {
  CreateTransferDto,
  ReceiveTransferDto,
  StockEventsQueryDto,
  StockSummaryQueryDto,
  TransfersQueryDto,
  WasteQueryDto,
} from './dto/stock-query.dto';
import { daysBetween } from './fifo';
import { dayOf, StockLedgerService } from './stock-ledger.service';

const DAY_MS = 86_400_000;

const HOUR_MS = 3_600_000;
const CHECK_HOUR = 3;

const invalidCursor = () =>
  new BadRequestException({
    code: 'VALIDATION_FAILED',
    message: 'Invalid cursor',
  });

function offset(cursor?: string): number {
  if (!cursor) return 0;
  const n = Number(Buffer.from(cursor, 'base64url').toString('utf8'));
  if (!Number.isInteger(n) || n < 0) throw invalidCursor();
  return n;
}

const nextCursor = (rows: number, limit: number, at: number) =>
  rows > limit
    ? Buffer.from(String(at + limit), 'utf8').toString('base64url')
    : null;

const TRANSFER_INCLUDE = {
  lines: {
    include: {
      variant: {
        select: { name: true, product: { select: { name: true } } },
      },
    },
    orderBy: [{ variantId: 'asc' }, { producedOn: 'asc' }],
  },
} satisfies Prisma.StockTransferInclude;

type TransferRow = Prisma.StockTransferGetPayload<{
  include: typeof TRANSFER_INCLUDE;
}>;

function formatTransfer(t: TransferRow) {
  return {
    id: t.id,
    fromBranchId: t.fromBranchId,
    toBranchId: t.toBranchId,
    status: t.status,
    sentByStaffId: t.sentByStaffId,
    sentAt: t.sentAt.toISOString(),
    receivedByStaffId: t.receivedByStaffId,
    receivedAt: t.receivedAt?.toISOString() ?? null,
    flagged: t.flagged,
    lines: t.lines.map((l) => ({
      variantId: l.variantId,
      productName: l.variant.product.name,
      variantName: l.variant.name,
      producedOn: dayOf(l.producedOn),
      quantitySent: l.quantitySent,
      quantityReceived: l.quantityReceived,
    })),
  };
}

/** Stock reads, transfers and the nightly check (M5 brief 4 and 5). */
@Injectable()
export class StockService
  implements OnApplicationBootstrap, OnApplicationShutdown
{
  private timer: NodeJS.Timeout | null = null;

  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ClockService,
    private readonly ledger: StockLedgerService,
  ) {}

  onApplicationBootstrap() {
    if (process.env.NODE_ENV === 'test') return;
    // Hourly tick; the check itself runs once a day at 03:00.
    this.timer = setInterval(() => void this.tick(), HOUR_MS);
    this.timer.unref();
  }

  onApplicationShutdown() {
    if (this.timer) clearInterval(this.timer);
  }

  private async tick() {
    if (this.clock.now().getHours() === CHECK_HOUR) await this.runCheck();
  }

  private scope(user: AuthenticatedUser): string[] | null {
    return user.permissions.includes('reports.all') ? null : user.branchIds;
  }

  private assertBranch(user: AuthenticatedUser, branchId: string) {
    const scope = this.scope(user);
    if (scope && !scope.includes(branchId)) {
      throw new ForbiddenException({
        code: 'PERMISSION_DENIED',
        message: 'You cannot see stock of this branch',
      });
    }
  }

  /** The device's branch: open lots and what was sold with no lot. */
  /**
   * One local day of production in the device's branch (M20): every entry
   * with its unit and undo, and per variant what was baked (net of undos)
   * and sold.
   */
  async productionLog(device: Device, date?: string) {
    const branch = await this.prisma.branch.findUniqueOrThrow({
      where: { id: device.branchId },
    });
    const tz = branch.timezone;
    const day = date ?? localDay(this.clock.now(), tz);
    // A wide UTC window, then the exact local day.
    const start = new Date(new Date(`${day}T00:00:00Z`).getTime() - DAY_MS);
    const end = new Date(new Date(`${day}T00:00:00Z`).getTime() + 2 * DAY_MS);
    const window = { gte: start, lt: end };
    const [entries, sales] = await this.prisma.$transaction([
      this.prisma.productionEntry.findMany({
        where: { branchId: device.branchId, occurredAt: window },
        include: {
          staff: { select: { displayName: true } },
          undoneBy: { select: { displayName: true } },
          variant: {
            select: { name: true, product: { select: { name: true } } },
          },
        },
        orderBy: { occurredAt: 'desc' },
      }),
      this.prisma.stockEvent.findMany({
        where: {
          branchId: device.branchId,
          kind: StockEventKind.SALE,
          occurredAt: window,
        },
        select: { variantId: true, quantity: true, occurredAt: true },
      }),
    ]);
    const onDay = <T extends { occurredAt: Date }>(rows: T[]) =>
      rows.filter((r) => localDay(r.occurredAt, tz) === day);
    const totals = new Map<
      string,
      {
        variantId: string;
        productName: string;
        variantName: string;
        produced: number;
        sold: number;
      }
    >();
    const items = onDay(entries);
    for (const e of items) {
      const t = totals.get(e.variantId) ?? {
        variantId: e.variantId,
        productName: e.variant.product.name,
        variantName: e.variant.name,
        produced: 0,
        sold: 0,
      };
      if (!e.undoneAt) t.produced += e.pieces;
      totals.set(e.variantId, t);
    }
    for (const s of onDay(sales)) {
      const t = totals.get(s.variantId);
      // Sales count down the ledger; a refund back is positive.
      if (t) t.sold -= s.quantity;
    }
    return {
      date: day,
      entries: items.map((e) => ({
        id: e.id,
        variantId: e.variantId,
        productName: e.variant.product.name,
        variantName: e.variant.name,
        staffId: e.staffId,
        staffName: e.staff.displayName,
        pieces: e.pieces,
        unitName: e.unitName,
        unitPieces: e.unitPieces,
        unitQty: e.unitHalves === null ? null : e.unitHalves / 2,
        note: e.note,
        occurredAt: e.occurredAt.toISOString(),
        undoneAt: e.undoneAt?.toISOString() ?? null,
        undoneByName: e.undoneBy?.displayName ?? null,
        undoReason: e.undoReason,
      })),
      totals: [...totals.values()].sort((a, b) => b.produced - a.produced),
    };
  }

  async branchStock(device: Device) {
    const [lots, shortages] = await this.prisma.$transaction(
      [
        this.prisma.stockLot.findMany({
          where: { branchId: device.branchId, quantityLeft: { gt: 0 } },
          orderBy: [{ producedOn: 'asc' }, { id: 'asc' }],
        }),
        this.prisma.stockEvent.groupBy({
          by: ['variantId'],
          where: { branchId: device.branchId, lotId: null },
          _sum: { quantity: true },
          orderBy: { variantId: 'asc' },
        }),
      ],
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
    return {
      generatedAt: this.clock.now().toISOString(),
      lots: lots.map((l) => ({
        id: l.id,
        variantId: l.variantId,
        producedOn: dayOf(l.producedOn),
        quantityLeft: l.quantityLeft,
      })),
      shortages: shortages
        .filter((s) => (s._sum?.quantity ?? 0) < 0)
        .map((s) => ({
          variantId: s.variantId,
          quantity: -(s._sum?.quantity ?? 0),
        })),
    };
  }

  async levels(user: AuthenticatedUser, branchId?: string) {
    if (branchId) this.assertBranch(user, branchId);
    const scope = this.scope(user);
    const where: Prisma.StockEventWhereInput = branchId
      ? { branchId }
      : scope
        ? { branchId: { in: scope } }
        : {};
    const sums = await this.prisma.stockEvent.groupBy({
      by: ['branchId', 'variantId'],
      where,
      _sum: { quantity: true },
    });
    const branches = new Map(
      (await this.prisma.branch.findMany()).map((b) => [b.id, b.timezone]),
    );
    const variants = new Map(
      (
        await this.prisma.productVariant.findMany({
          where: { id: { in: sums.map((s) => s.variantId) } },
          include: { product: true },
        })
      ).map((v) => [v.id, v]),
    );
    const lots = await this.prisma.stockLot.findMany({
      where: {
        quantityLeft: { gt: 0 },
        variantId: { in: [...variants.keys()] },
      },
    });
    const now = this.clock.now();
    return {
      items: sums.map((s) => {
        const v = variants.get(s.variantId)!;
        const today = localDay(now, branches.get(s.branchId)!);
        let fresh = 0;
        let dayOld = 0;
        let wasteDue = 0;
        for (const l of lots) {
          if (l.branchId !== s.branchId || l.variantId !== s.variantId) {
            continue;
          }
          const age = daysBetween(dayOf(l.producedOn), today);
          const { dayOldDiscountAfterDays: old, dayOldWasteAfterDays: end } =
            v.product;
          if (end != null && age >= end) wasteDue += l.quantityLeft;
          if (old != null && age >= old) dayOld += l.quantityLeft;
          else fresh += l.quantityLeft;
        }
        return {
          branchId: s.branchId,
          variantId: s.variantId,
          productName: v.product.name,
          variantName: v.name,
          onHand: s._sum.quantity ?? 0,
          freshUnits: fresh,
          dayOldUnits: dayOld,
          wasteDueUnits: wasteDue,
        };
      }),
    };
  }

  async events(user: AuthenticatedUser, q: StockEventsQueryDto) {
    this.assertBranch(user, q.branchId);
    const limit = q.limit ?? 50;
    const at = offset(q.cursor);
    const rows = await this.prisma.stockEvent.findMany({
      where: {
        branchId: q.branchId,
        ...(q.variantId ? { variantId: q.variantId } : {}),
        ...(q.kind ? { kind: q.kind as StockEventKind } : {}),
      },
      orderBy: [{ occurredAt: 'desc' }, { id: 'desc' }],
      skip: at,
      take: limit + 1,
      include: {
        variant: {
          select: { name: true, product: { select: { name: true } } },
        },
      },
    });
    const page = rows.slice(0, limit);
    const staffIds = [
      ...new Set(page.map((e) => e.staffId).filter((x): x is string => !!x)),
    ];
    const staff = new Map(
      (
        await this.prisma.staff.findMany({
          where: { id: { in: staffIds } },
          select: { id: true, displayName: true },
        })
      ).map((s) => [s.id, s.displayName]),
    );
    return {
      items: page.map((e) => ({
        id: e.id,
        kind: e.kind,
        quantity: e.quantity,
        lotId: e.lotId,
        referenceType: e.referenceType,
        referenceId: e.referenceId,
        staffId: e.staffId,
        occurredAt: e.occurredAt.toISOString(),
        variantId: e.variantId,
        productName: e.variant.product.name,
        variantName: e.variant.name,
        staffName: e.staffId ? (staff.get(e.staffId) ?? null) : null,
      })),
      nextCursor: nextCursor(rows.length, limit, at),
    };
  }

  /**
   * Inventario Resumen (M21): stock value at cost now, and for the period
   * (default the last 7 days) what was baked, sold and wasted, waste by
   * reason and the products with the most waste.
   */
  async summary(user: AuthenticatedUser, q: StockSummaryQueryDto) {
    if (q.branchId) this.assertBranch(user, q.branchId);
    const scope = this.scope(user);
    const branchWhere = q.branchId
      ? { branchId: q.branchId }
      : scope
        ? { branchId: { in: scope } }
        : {};
    const to = q.to ? new Date(q.to) : this.clock.now();
    const from = q.from
      ? new Date(q.from)
      : new Date(to.getTime() - 7 * DAY_MS);
    const period = { occurredAt: { gte: from, lt: to } };

    const kinds = await this.prisma.stockEvent.groupBy({
      by: ['kind'],
      where: {
        ...branchWhere,
        ...period,
        kind: { in: ['PRODUCTION', 'SALE', 'REFUND_RETURN'] },
      },
      _sum: { quantity: true },
    });
    const sumOf = (k: StockEventKind) =>
      kinds.find((r) => r.kind === k)?._sum.quantity ?? 0;

    const waste = await this.prisma.stockWaste.findMany({
      where: { ...branchWhere, ...period },
      select: {
        variantId: true,
        quantity: true,
        reason: true,
        costCents: true,
        variant: {
          select: { name: true, product: { select: { name: true } } },
        },
      },
    });
    const byReason = new Map<string, { units: number; costCents: number }>();
    const byVariant = new Map<
      string,
      {
        productName: string;
        variantName: string;
        units: number;
        costCents: number;
      }
    >();
    for (const w of waste) {
      const cost = w.quantity * (w.costCents ?? 0);
      const r = byReason.get(w.reason) ?? { units: 0, costCents: 0 };
      r.units += w.quantity;
      r.costCents += cost;
      byReason.set(w.reason, r);
      const v = byVariant.get(w.variantId) ?? {
        productName: w.variant.product.name,
        variantName: w.variant.name,
        units: 0,
        costCents: 0,
      };
      v.units += w.quantity;
      v.costCents += cost;
      byVariant.set(w.variantId, v);
    }

    const lots = await this.prisma.stockLot.groupBy({
      by: ['variantId'],
      where: { ...branchWhere, quantityLeft: { gt: 0 } },
      _sum: { quantityLeft: true },
    });
    const costs = new Map(
      (
        await this.prisma.productVariant.findMany({
          where: { id: { in: lots.map((l) => l.variantId) } },
          select: { id: true, costCents: true },
        })
      ).map((v) => [v.id, v.costCents]),
    );
    let stockValueCents = 0;
    let uncosted = 0;
    for (const l of lots) {
      const c = costs.get(l.variantId);
      if (c == null) uncosted++;
      else stockValueCents += c * (l._sum.quantityLeft ?? 0);
    }

    return {
      from: from.toISOString(),
      to: to.toISOString(),
      producedUnits: sumOf('PRODUCTION'),
      soldUnits: -(sumOf('SALE') + sumOf('REFUND_RETURN')),
      wastedUnits: waste.reduce((a, w) => a + w.quantity, 0),
      wasteCostCents: [...byReason.values()].reduce(
        (a, r) => a + r.costCents,
        0,
      ),
      wasteByReason: [...byReason.entries()]
        .map(([reason, r]) => ({ reason, ...r }))
        .sort((a, b) => b.units - a.units),
      topWaste: [...byVariant.entries()]
        .map(([variantId, v]) => ({ variantId, ...v }))
        .sort((a, b) => b.costCents - a.costCents || b.units - a.units)
        .slice(0, 5),
      stockValueCents,
      uncostedVariants: uncosted,
    };
  }

  async waste(user: AuthenticatedUser, q: WasteQueryDto) {
    if (q.branchId) this.assertBranch(user, q.branchId);
    const scope = this.scope(user);
    const where: Prisma.StockWasteWhereInput = {
      ...(q.branchId
        ? { branchId: q.branchId }
        : scope
          ? { branchId: { in: scope } }
          : {}),
      ...(q.reason ? { reason: q.reason } : {}),
      ...(q.from || q.to
        ? {
            occurredAt: {
              ...(q.from ? { gte: new Date(q.from) } : {}),
              ...(q.to ? { lt: new Date(q.to) } : {}),
            },
          }
        : {}),
    };
    const limit = q.limit ?? 50;
    const at = offset(q.cursor);
    const rows = await this.prisma.stockWaste.findMany({
      where,
      orderBy: [{ occurredAt: 'desc' }, { id: 'desc' }],
      skip: at,
      take: limit + 1,
      include: {
        variant: {
          select: { name: true, product: { select: { name: true } } },
        },
      },
    });
    const costed = await this.prisma.stockWaste.findMany({
      where: { ...where, costCents: { not: null } },
      select: { quantity: true, costCents: true },
    });
    return {
      items: rows.slice(0, limit).map((w) => ({
        id: w.id,
        branchId: w.branchId,
        variantId: w.variantId,
        productName: w.variant.product.name,
        variantName: w.variant.name,
        quantity: w.quantity,
        reason: w.reason,
        staffId: w.staffId,
        occurredAt: w.occurredAt.toISOString(),
        costCents: w.costCents,
      })),
      nextCursor: nextCursor(rows.length, limit, at),
      totalCostCents: costed.reduce(
        (a, w) => a + w.quantity * (w.costCents ?? 0),
        0,
      ),
    };
  }

  async transfers(user: AuthenticatedUser, q: TransfersQueryDto) {
    const scope = this.scope(user);
    const limit = q.limit ?? 50;
    const at = offset(q.cursor);
    const rows = await this.prisma.stockTransfer.findMany({
      where: {
        ...(q.status ? { status: q.status } : {}),
        ...(scope
          ? {
              OR: [
                { fromBranchId: { in: scope } },
                { toBranchId: { in: scope } },
              ],
            }
          : {}),
      },
      orderBy: [{ sentAt: 'desc' }, { id: 'desc' }],
      skip: at,
      take: limit + 1,
      include: TRANSFER_INCLUDE,
    });
    return {
      items: rows.slice(0, limit).map(formatTransfer),
      nextCursor: nextCursor(rows.length, limit, at),
    };
  }

  /** Stock leaves the sender at once, oldest first (M5.4). */
  async send(user: AuthenticatedUser, dto: CreateTransferDto) {
    this.assertBranch(user, dto.fromBranchId);
    if (dto.fromBranchId === dto.toBranchId) {
      throw new BadRequestException({
        code: 'VALIDATION_FAILED',
        message: 'A transfer needs two branches',
      });
    }
    const ids = dto.lines.map((l) => l.variantId);
    if (new Set(ids).size !== ids.length) {
      throw new BadRequestException({
        code: 'VALIDATION_FAILED',
        message: 'A variant repeats',
      });
    }
    const to = await this.prisma.branch.findUnique({
      where: { id: dto.toBranchId },
    });
    if (!to) {
      throw new NotFoundException({
        code: 'NOT_FOUND',
        message: 'Branch not found',
      });
    }
    const id = uuidv7();
    const now = this.clock.now();
    const transfer = await this.prisma.$transaction(async (tx) => {
      await tx.stockTransfer.create({
        data: {
          id,
          fromBranchId: dto.fromBranchId,
          toBranchId: dto.toBranchId,
          sentByStaffId: user.staffId,
          sentAt: now,
        },
      });
      for (const l of [...dto.lines].sort((a, b) =>
        a.variantId.localeCompare(b.variantId),
      )) {
        await this.ledger.lock(tx, dto.fromBranchId, l.variantId);
        const lots = await tx.stockLot.findMany({
          where: { branchId: dto.fromBranchId, variantId: l.variantId },
        });
        const left = lots.reduce((a, x) => a + x.quantityLeft, 0);
        if (left < l.quantity) {
          throw new ConflictException({
            code: 'CONFLICT',
            message: 'Not enough stock to send',
          });
        }
        const { takes } = await this.ledger.take(tx, {
          branchId: dto.fromBranchId,
          variantId: l.variantId,
          quantity: l.quantity,
          kind: StockEventKind.TRANSFER_OUT,
          referenceType: 'transfer',
          referenceId: id,
          staffId: user.staffId,
          occurredAt: now,
        });
        // Lots keep their date across branches: old bread stays old.
        const byDay = new Map<string, number>();
        for (const t of takes) {
          const day = dayOf(lots.find((x) => x.id === t.lotId)!.producedOn);
          byDay.set(day, (byDay.get(day) ?? 0) + t.quantity);
        }
        for (const [day, quantity] of byDay) {
          await tx.stockTransferLine.create({
            data: {
              transferId: id,
              variantId: l.variantId,
              producedOn: new Date(`${day}T00:00:00Z`),
              quantitySent: quantity,
            },
          });
        }
      }
      await tx.auditLog.create({
        data: {
          id: uuidv7(),
          occurredAt: now,
          action: 'stock.transfer_sent',
          branchId: dto.fromBranchId,
          actorStaffId: user.staffId,
          entityType: 'stock_transfer',
          entityId: id,
          data: { toBranchId: dto.toBranchId },
        },
      });
      return tx.stockTransfer.findUniqueOrThrow({
        where: { id },
        include: TRANSFER_INCLUDE,
      });
    });
    return formatTransfer(transfer);
  }

  /** What arrived enters stock; a difference is flagged (M5.4). */
  async receive(user: AuthenticatedUser, id: string, dto: ReceiveTransferDto) {
    const now = this.clock.now();
    const transfer = await this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT 1 FROM "stock_transfer" WHERE "id" = ${id}::uuid FOR UPDATE`;
      const t = await tx.stockTransfer.findUnique({
        where: { id },
        include: { lines: true },
      });
      const scope = this.scope(user);
      if (!t || (scope && !scope.includes(t.toBranchId))) {
        throw new NotFoundException({
          code: 'NOT_FOUND',
          message: 'Transfer not found',
        });
      }
      if (t.status !== TransferStatus.SENT) {
        throw new ConflictException({
          code: 'CONFLICT',
          message: 'This transfer was already received',
        });
      }
      const key = (variantId: string, day: string) => `${variantId}|${day}`;
      const given = new Map(
        dto.lines.map((l) => [
          key(l.variantId, l.producedOn),
          l.quantityReceived,
        ]),
      );
      if (
        given.size !== t.lines.length ||
        t.lines.some((l) => !given.has(key(l.variantId, dayOf(l.producedOn))))
      ) {
        throw new BadRequestException({
          code: 'VALIDATION_FAILED',
          message: 'Give one row per line of the transfer',
        });
      }
      let flagged = false;
      for (const l of t.lines) {
        const day = dayOf(l.producedOn);
        const quantity = given.get(key(l.variantId, day))!;
        if (quantity !== l.quantitySent) flagged = true;
        await tx.stockTransferLine.update({
          where: {
            transferId_variantId_producedOn: {
              transferId: id,
              variantId: l.variantId,
              producedOn: l.producedOn,
            },
          },
          data: { quantityReceived: quantity },
        });
        if (quantity === 0) continue;
        await this.ledger.lock(tx, t.toBranchId, l.variantId);
        await this.ledger.addLot(
          tx,
          {
            branchId: t.toBranchId,
            variantId: l.variantId,
            quantity,
            kind: StockEventKind.TRANSFER_IN,
            referenceType: 'transfer',
            referenceId: id,
            staffId: user.staffId,
            occurredAt: now,
          },
          day,
        );
      }
      await tx.stockTransfer.update({
        where: { id },
        data: {
          status: TransferStatus.RECEIVED,
          receivedByStaffId: user.staffId,
          receivedAt: now,
          flagged,
        },
      });
      const audit = {
        occurredAt: now,
        branchId: t.toBranchId,
        actorStaffId: user.staffId,
        entityType: 'stock_transfer',
        entityId: id,
        data: { flagged },
      };
      await tx.auditLog.create({
        data: { ...audit, id: uuidv7(), action: 'stock.transfer_received' },
      });
      if (flagged) {
        await tx.auditLog.create({
          data: { ...audit, id: uuidv7(), action: 'stock.transfer_mismatch' },
        });
      }
      return tx.stockTransfer.findUniqueOrThrow({
        where: { id },
        include: TRANSFER_INCLUDE,
      });
    });
    return formatTransfer(transfer);
  }

  /**
   * Proves every lot equals its ledger rows (M5.6). It reports and never
   * corrects: a mismatch means something wrote outside the ledger.
   */
  async runCheck() {
    const { rows, bad } = await this.prisma.$transaction(
      async (tx) => {
        const lots = await tx.stockLot.findMany({
          select: {
            id: true,
            branchId: true,
            variantId: true,
            quantityLeft: true,
          },
        });
        const sums = new Map(
          (
            await tx.stockEvent.groupBy({
              by: ['lotId'],
              where: { lotId: { not: null } },
              _sum: { quantity: true },
            })
          ).map((s) => [s.lotId, s._sum.quantity ?? 0]),
        );
        return {
          rows: lots.length,
          bad: lots.filter((l) => (sums.get(l.id) ?? 0) !== l.quantityLeft),
        };
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
    const checkedAt = this.clock.now();
    await this.prisma.$transaction(async (tx) => {
      await tx.stockCheck.create({
        data: {
          id: uuidv7(),
          checkedAt,
          rowsChecked: rows,
          mismatches: bad.length,
        },
      });
      for (const l of bad) {
        await tx.auditLog.create({
          data: {
            id: uuidv7(),
            occurredAt: checkedAt,
            action: 'stock.ledger_mismatch',
            branchId: l.branchId,
            entityType: 'stock_lot',
            entityId: l.id,
            data: { variantId: l.variantId, quantityLeft: l.quantityLeft },
          },
        });
      }
    });
    return { rows, mismatches: bad.length };
  }

  async latestCheck() {
    const c = await this.prisma.stockCheck.findFirst({
      orderBy: { checkedAt: 'desc' },
    });
    return {
      checkedAt: c?.checkedAt.toISOString() ?? null,
      rowsChecked: c?.rowsChecked ?? 0,
      mismatches: c?.mismatches ?? 0,
    };
  }
}
