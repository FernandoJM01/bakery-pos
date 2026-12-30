import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  CashCount,
  CashCountStage,
  CashMovementKind,
  PaymentMethod,
  Prisma,
  ShiftStatus,
} from '@prisma/client';
import { v7 as uuidv7 } from 'uuid';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { PrismaService } from '../prisma/prisma.service';
import { SALE_SETTINGS } from '../sales/sale-settings';
import { closeResult } from './cash-totals';
import { ShiftReviewDto, ShiftsQueryDto } from './dto/shifts-query.dto';
import { computeZReport } from './z-report';

const SUMMARY_INCLUDE = {
  device: { select: { folioPrefix: true, name: true, tillNumber: true } },
  branch: { select: { name: true } },
  openedBy: { select: { displayName: true } },
  closedBy: { select: { displayName: true } },
  reviewedBy: { select: { displayName: true } },
} satisfies Prisma.CashShiftInclude;

/** Sales of a shift: how many and what they added up to (M24). */
type SaleStats = { count: number; totalCents: number };

type SummaryRow = Prisma.CashShiftGetPayload<{
  include: typeof SUMMARY_INCLUDE;
}>;

const notFound = () =>
  new NotFoundException({ code: 'NOT_FOUND', message: 'Shift not found' });

/** `SUC1-02-Z0012` */
export function zLabel(prefix: string | null, zNumber: number | null) {
  if (zNumber == null) return null;
  return `${prefix ?? ''}-Z${String(zNumber).padStart(4, '0')}`;
}

function summary(s: SummaryRow, stats?: SaleStats) {
  return {
    id: s.id,
    branchId: s.branchId,
    deviceId: s.deviceId,
    status: s.status,
    zNumber: s.zNumber,
    zLabel: zLabel(s.device.folioPrefix, s.zNumber),
    openedAt: s.openedAt.toISOString(),
    openedByStaffId: s.openedByStaffId,
    openedByName: s.openedBy.displayName,
    closedAt: s.closedAt?.toISOString() ?? null,
    closedByStaffId: s.closedByStaffId,
    closedByName: s.closedBy?.displayName ?? null,
    floatCents: s.floatCents,
    expectedCents: s.expectedCents,
    countedCents: s.countedCents,
    varianceCents: s.varianceCents,
    flagged: s.flagged,
    // M24
    branchName: s.branch.name,
    deviceName: s.device.name,
    tillNumber: s.device.tillNumber,
    saleCount: stats?.count ?? 0,
    salesCents: stats?.totalCents ?? 0,
    toleranceCents: SALE_SETTINGS.cashVarianceFlagCents,
    needsReview: s.flagged && s.reviewedAt == null,
    reviewedAt: s.reviewedAt?.toISOString() ?? null,
    reviewedByName: s.reviewedBy?.displayName ?? null,
    reviewReason: s.reviewReason,
    chargedToStaff: s.chargedToStaff,
  };
}

function encodeCursor(s: SummaryRow) {
  return Buffer.from(`${s.openedAt.toISOString()}|${s.id}`, 'utf8').toString(
    'base64url',
  );
}

function decodeCursor(cursor: string) {
  const [at, id] = Buffer.from(cursor, 'base64url').toString('utf8').split('|');
  const openedAt = new Date(at ?? '');
  if (Number.isNaN(openedAt.getTime()) || !/^[0-9a-f-]{36}$/i.test(id ?? '')) {
    throw new BadRequestException({
      code: 'VALIDATION_FAILED',
      message: 'Invalid cursor',
    });
  }
  return { openedAt, id };
}

const countRows = (rows: CashCount[], stage: CashCountStage) =>
  rows
    .filter((r) => r.stage === stage)
    .sort((a, b) => b.denominationCents - a.denominationCents)
    .map((r) => ({
      denominationCents: r.denominationCents,
      quantity: r.quantity,
    }));

/** Shifts for the back office (M4 brief 5). */
@Injectable()
export class ShiftsService {
  constructor(private readonly prisma: PrismaService) {}

  private scope(user: AuthenticatedUser): string[] | null {
    return user.permissions.includes('reports.all') ? null : user.branchIds;
  }

  async list(user: AuthenticatedUser, q: ShiftsQueryDto) {
    const scope = this.scope(user);
    if (q.branchId && scope && !scope.includes(q.branchId)) {
      throw new ForbiddenException({
        code: 'PERMISSION_DENIED',
        message: 'You cannot see shifts of this branch',
      });
    }
    const limit = q.limit ?? 50;
    const and: Prisma.CashShiftWhereInput[] = [];
    if (scope) and.push({ branchId: { in: scope } });
    if (q.branchId) and.push({ branchId: q.branchId });
    if (q.deviceId) and.push({ deviceId: q.deviceId });
    if (q.flagged !== undefined) and.push({ flagged: q.flagged });
    if (q.status) and.push({ status: q.status });
    if (q.review === 'pending') {
      and.push({ flagged: true, reviewedAt: null });
    }
    if (q.review === 'done') and.push({ reviewedAt: { not: null } });
    if (q.from) and.push({ openedAt: { gte: new Date(q.from) } });
    if (q.to) and.push({ openedAt: { lt: new Date(q.to) } });
    if (q.cursor) {
      const c = decodeCursor(q.cursor);
      and.push({
        OR: [
          { openedAt: { lt: c.openedAt } },
          { openedAt: c.openedAt, id: { lt: c.id } },
        ],
      });
    }
    const rows = await this.prisma.cashShift.findMany({
      where: { AND: and },
      orderBy: [{ openedAt: 'desc' }, { id: 'desc' }],
      take: limit + 1,
      include: SUMMARY_INCLUDE,
    });
    const page = rows.slice(0, limit);
    const stats = await this.saleStats(page.map((r) => r.id));
    return {
      items: page.map((r) => summary(r, stats.get(r.id))),
      nextCursor:
        rows.length > limit ? encodeCursor(page[page.length - 1]) : null,
    };
  }

  async get(user: AuthenticatedUser, id: string) {
    const shift = await this.prisma.cashShift.findUnique({
      where: { id },
      include: {
        ...SUMMARY_INCLUDE,
        counts: true,
        movements: { orderBy: { occurredAt: 'asc' } },
        notes: { orderBy: { createdAt: 'asc' } },
      },
    });
    const scope = this.scope(user);
    // Another branch's shift reads as missing, not forbidden.
    if (!shift || (scope && !scope.includes(shift.branchId))) throw notFound();

    const closed = shift.status === ShiftStatus.CLOSED;
    const stats = await this.saleStats([shift.id]);
    return {
      ...summary(shift, stats.get(shift.id)),
      ...(await this.cashDetail(shift.id, shift.floatCents)),
      openCount: countRows(shift.counts, CashCountStage.OPEN),
      closeCount: closed ? countRows(shift.counts, CashCountStage.CLOSE) : null,
      movements: shift.movements.map((m) => ({
        id: m.id,
        kind: m.kind,
        amountCents: m.amountCents,
        reason: m.reason,
        note: m.note,
        payee: m.payee,
        staffId: m.staffId,
        approverStaffId: m.approverStaffId,
        occurredAt: m.occurredAt.toISOString(),
        // Caja sin PIN (30 Dec 2026)
        noPin: m.noPin,
        urgent: m.urgent,
        slipFolio: m.slipFolio,
      })),
      notes: shift.notes.map((n) => ({
        staffId: n.staffId,
        note: n.note,
        createdAt: n.createdAt.toISOString(),
      })),
      zReport: closed ? await this.zReport(shift.id, shift.movements) : null,
    };
  }

  private async saleStats(ids: string[]): Promise<Map<string, SaleStats>> {
    if (ids.length === 0) return new Map();
    const rows = await this.prisma.sale.groupBy({
      by: ['shiftId'],
      where: { shiftId: { in: ids } },
      _count: { _all: true },
      _sum: { totalCents: true },
    });
    return new Map(
      rows.map((r) => [
        r.shiftId!,
        { count: r._count._all, totalCents: r._sum.totalCents ?? 0 },
      ]),
    );
  }

  /**
   * M24: how the drawer adds up (the same sum the close checks, so an open
   * shift shows what should be in it now), sales by payment method, the
   * folio range, refunds and order prepayments for the timeline.
   */
  private async cashDetail(shiftId: string, floatCents: number) {
    const [payments, cashRefunds, refunds, prepaid, movements, folios] =
      await Promise.all([
        this.prisma.payment.findMany({
          where: { sale: { shiftId } },
          select: { method: true, amountCents: true, saleId: true },
        }),
        this.prisma.refund.findMany({
          where: {
            shiftId,
            sale: { payments: { some: { method: PaymentMethod.CASH } } },
          },
          select: { totalCents: true },
        }),
        this.prisma.refund.findMany({
          where: { shiftId },
          orderBy: { occurredAt: 'asc' },
          select: {
            id: true,
            occurredAt: true,
            totalCents: true,
            sale: { select: { folio: true } },
          },
        }),
        this.prisma.prepaidEntry.findMany({
          where: { shiftId, kind: 'PAYMENT' },
          orderBy: { occurredAt: 'asc' },
          select: {
            occurredAt: true,
            amountCents: true,
            customer: { select: { name: true } },
          },
        }),
        this.prisma.cashMovement.findMany({
          where: { shiftId },
          select: { kind: true, amountCents: true },
        }),
        this.prisma.sale.aggregate({
          where: { shiftId },
          _min: { folio: true },
          _max: { folio: true },
        }),
      ]);
    const cash = payments.filter((p) => p.method === PaymentMethod.CASH);
    const amountsOf = (kind: CashMovementKind) =>
      movements.filter((m) => m.kind === kind).map((m) => m.amountCents);
    const sum = (xs: number[]) => xs.reduce((a, b) => a + b, 0);
    const expected = closeResult(
      {
        floatCents,
        saleAmountsCents: cash.map((p) => p.amountCents),
        cashInCents: amountsOf(CashMovementKind.IN),
        cashOutCents: amountsOf(CashMovementKind.OUT),
        refundsCents: cashRefunds.map((r) => r.totalCents),
        prepaymentsCents: prepaid.map((p) => p.amountCents),
      },
      0,
      SALE_SETTINGS.cashVarianceFlagCents,
    ).expectedCents;
    const byMethod = new Map<string, { sales: Set<string>; cents: number }>();
    for (const p of payments) {
      const m = byMethod.get(p.method) ?? { sales: new Set(), cents: 0 };
      m.sales.add(p.saleId);
      m.cents += p.amountCents;
      byMethod.set(p.method, m);
    }
    return {
      cash: {
        floatCents,
        cashSalesCents: sum(cash.map((p) => p.amountCents)),
        cashSaleCount: new Set(cash.map((p) => p.saleId)).size,
        prepaidCents: sum(prepaid.map((p) => p.amountCents)),
        cashInCents: sum(amountsOf(CashMovementKind.IN)),
        cashOutCents: sum(amountsOf(CashMovementKind.OUT)),
        cashRefundsCents: sum(cashRefunds.map((r) => r.totalCents)),
        expectedCents: expected,
      },
      payments: [...byMethod.entries()]
        .map(([method, m]) => ({
          method,
          saleCount: m.sales.size,
          amountCents: m.cents,
        }))
        .sort((a, b) => b.amountCents - a.amountCents),
      firstFolio: folios._min.folio,
      lastFolio: folios._max.folio,
      refunds: refunds.map((r) => ({
        id: r.id,
        occurredAt: r.occurredAt.toISOString(),
        totalCents: r.totalCents,
        folio: r.sale.folio,
      })),
      prepayments: prepaid.map((p) => ({
        occurredAt: p.occurredAt.toISOString(),
        amountCents: p.amountCents,
        customerName: p.customer.name,
      })),
    };
  }

  /**
   * M24: a manager records what happened with a difference, once. A
   * difference over the tolerance needs a note. Writes `cash.shift_reviewed`.
   */
  async review(user: AuthenticatedUser, id: string, dto: ShiftReviewDto) {
    const shift = await this.prisma.cashShift.findUnique({ where: { id } });
    const scope = this.scope(user);
    if (!shift || (scope && !scope.includes(shift.branchId))) throw notFound();
    if (shift.status !== ShiftStatus.CLOSED || !shift.varianceCents) {
      throw new BadRequestException({
        code: 'VALIDATION_FAILED',
        message: 'Only a closed shift with a difference can be reviewed',
      });
    }
    if (shift.reviewedAt) {
      throw new ConflictException({
        code: 'ALREADY_REVIEWED',
        message: 'This difference was already reviewed',
      });
    }
    const note = dto.note?.trim() ?? '';
    if (
      Math.abs(shift.varianceCents) > SALE_SETTINGS.cashVarianceFlagCents &&
      !note
    ) {
      throw new BadRequestException({
        code: 'VALIDATION_FAILED',
        message: 'A difference over the tolerance needs a note',
      });
    }
    await this.prisma.$transaction(async (tx) => {
      await tx.cashShift.update({
        where: { id },
        data: {
          reviewedAt: new Date(),
          reviewedByStaffId: user.staffId,
          reviewReason: dto.reason,
          chargedToStaff: dto.chargeToStaff ?? false,
        },
      });
      if (note) {
        await tx.cashShiftNote.create({
          data: { id: uuidv7(), shiftId: id, staffId: user.staffId, note },
        });
      }
      await tx.auditLog.create({
        data: {
          id: uuidv7(),
          action: 'cash.shift_reviewed',
          branchId: shift.branchId,
          actorStaffId: user.staffId,
          entityType: 'cash_shift',
          entityId: id,
          data: {
            reason: dto.reason,
            note: note || null,
            varianceCents: shift.varianceCents,
            chargedToStaff: dto.chargeToStaff ?? false,
          },
        },
      });
    });
    return this.get(user, id);
  }

  private async zReport(
    shiftId: string,
    movements: { kind: 'IN' | 'OUT'; reason: string; amountCents: number }[],
  ) {
    const [sales, refunds] = await Promise.all([
      this.prisma.sale.findMany({
        where: { shiftId },
        include: { lines: true },
      }),
      this.prisma.refund.findMany({
        where: { shiftId },
        include: { lines: true, sale: { include: { lines: true } } },
      }),
    ]);
    return computeZReport(
      sales,
      refunds.map((r) => ({
        kind: r.kind,
        totalCents: r.totalCents,
        lines: r.lines.map((l) => {
          const line = r.sale.lines.find((x) => x.lineNo === l.lineNo)!;
          return {
            ivaBp: line.ivaBp,
            iepsBp: line.iepsBp,
            baseCents: l.baseCents,
            iepsCents: l.iepsCents,
            ivaCents: l.ivaCents,
          };
        }),
      })),
      movements,
      (
        await this.prisma.prepaidEntry.aggregate({
          where: { shiftId, kind: 'PAYMENT' },
          _sum: { amountCents: true },
        })
      )._sum.amountCents ?? 0,
    );
  }

  async addNote(user: AuthenticatedUser, id: string, note: string) {
    const shift = await this.prisma.cashShift.findUnique({ where: { id } });
    const scope = this.scope(user);
    if (!shift || (scope && !scope.includes(shift.branchId))) throw notFound();
    await this.prisma.$transaction(async (tx) => {
      await tx.cashShiftNote.create({
        data: { id: uuidv7(), shiftId: id, staffId: user.staffId, note },
      });
      await tx.auditLog.create({
        data: {
          id: uuidv7(),
          action: 'cash.note_added',
          branchId: shift.branchId,
          actorStaffId: user.staffId,
          entityType: 'cash_shift',
          entityId: id,
          data: { note },
        },
      });
    });
    return this.get(user, id);
  }
}
