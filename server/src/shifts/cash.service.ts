import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { v7 as uuidv7 } from 'uuid';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { ClockService } from '../common/clock.service';
import { PrismaService } from '../prisma/prisma.service';
import { CashRules, loadCashRules } from './cash-rules';
import {
  CashSettingsDto,
  NoPinQueryDto,
  NoPinReviewDto,
} from './dto/cash-settings.dto';

const ID = 'default';

/** Shown in this order: what needs the owner first. */
export type NoPinState =
  'URGENT' | 'PENDING' | 'NOTICE' | 'REVIEWED' | 'UNAUTHORIZED';

const ORDER: Record<NoPinState, number> = {
  URGENT: 0,
  PENDING: 1,
  NOTICE: 2,
  REVIEWED: 3,
  UNAUTHORIZED: 3,
};

const INCLUDE = {
  staff: { select: { displayName: true } },
  shift: {
    select: {
      branchId: true,
      openedAt: true,
      branch: { select: { name: true } },
      device: { select: { name: true, tillNumber: true } },
    },
  },
  review: { include: { reviewedBy: { select: { displayName: true } } } },
} satisfies Prisma.CashMovementInclude;

type Row = Prisma.CashMovementGetPayload<{ include: typeof INCLUDE }>;

/** Entradas only show as a notice; salidas wait for the owner. */
export function stateOf(m: {
  kind: string;
  urgent: boolean;
  outsideRules: boolean;
  review: { outcome: string } | null;
}): NoPinState {
  if (m.review) {
    return m.review.outcome === 'UNAUTHORIZED' ? 'UNAUTHORIZED' : 'REVIEWED';
  }
  if (m.kind === 'IN' && !m.outsideRules) return 'NOTICE';
  return m.urgent || m.outsideRules ? 'URGENT' : 'PENDING';
}

/** What still needs the owner: urgent and pending salidas. */
const PENDING_WHERE: Prisma.CashMovementWhereInput = {
  noPin: true,
  review: null,
  OR: [{ kind: 'OUT' }, { outsideRules: true }],
};

function item(m: Row) {
  return {
    id: m.id,
    shiftId: m.shiftId,
    branchId: m.shift.branchId,
    branchName: m.shift.branch.name,
    deviceName: m.shift.device.name,
    tillNumber: m.shift.device.tillNumber,
    shiftOpenedAt: m.shift.openedAt.toISOString(),
    kind: m.kind,
    amountCents: m.amountCents,
    reason: m.reason,
    note: m.note,
    payee: m.payee,
    staffId: m.staffId,
    staffName: m.staff.displayName,
    occurredAt: m.occurredAt.toISOString(),
    urgent: m.urgent,
    urgentReason: m.urgentReason,
    slipFolio: m.slipFolio,
    outsideRules: m.outsideRules,
    state: stateOf(m),
    reviewNote: m.review?.note ?? null,
    reviewedAt: m.review?.reviewedAt.toISOString() ?? null,
    reviewedByName: m.review?.reviewedBy.displayName ?? null,
  };
}

/**
 * Caja sin PIN (Fernando, 30 Dec 2026): the owner's rules for what a
 * cashier may do without a PIN, and the review of what they did.
 */
@Injectable()
export class CashService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ClockService,
  ) {}

  private scope(user: AuthenticatedUser): string[] | null {
    return user.permissions.includes('reports.all') ? null : user.branchIds;
  }

  async settings(): Promise<CashRules & { updatedAt: string | null }> {
    const row = await this.prisma.cashSettings.findUnique({
      where: { id: ID },
    });
    return {
      ...(await loadCashRules(this.prisma)),
      updatedAt: row?.updatedAt.toISOString() ?? null,
    };
  }

  async save(user: AuthenticatedUser, dto: CashSettingsDto) {
    const fields = {
      cashInNoPin: dto.cashInNoPin,
      cashOutNoPinLimitCents: dto.cashOutNoPinLimitCents,
      safeDropNoPin: dto.safeDropNoPin,
      bankDropNoPin: dto.bankDropNoPin,
      allowUrgent: dto.allowUrgent,
      mermaPieceLimit: dto.mermaPieceLimit,
      mermaValueLimitCents: dto.mermaValueLimitCents,
      updatedById: user.staffId,
    };
    await this.prisma.$transaction(async (tx) => {
      await tx.cashSettings.upsert({
        where: { id: ID },
        create: { id: ID, ...fields },
        update: fields,
      });
      await tx.auditLog.create({
        data: {
          id: uuidv7(),
          occurredAt: this.clock.now(),
          action: 'settings.cash_changed',
          actorStaffId: user.staffId,
          entityType: 'cash_settings',
          entityId: ID,
          data: { ...dto },
        },
      });
    });
    return this.settings();
  }

  /**
   * Movements made without a PIN, what needs the owner first: Urgente,
   * Por revisar, the entradas shown as Aviso, then those already reviewed.
   * `pendingCount` is what the sidebar badge shows.
   */
  async noPin(user: AuthenticatedUser, q: NoPinQueryDto) {
    const scope = this.scope(user);
    if (q.branchId && scope && !scope.includes(q.branchId)) {
      throw new ForbiddenException({
        code: 'PERMISSION_DENIED',
        message: 'You cannot see movements of this branch',
      });
    }
    const branch: Prisma.CashMovementWhereInput = {
      shift: {
        ...(scope ? { branchId: { in: scope } } : {}),
        ...(q.branchId ? { branchId: q.branchId } : {}),
      },
    };
    const where: Prisma.CashMovementWhereInput =
      q.status === 'all'
        ? { noPin: true, ...branch }
        : { noPin: true, review: null, ...branch };
    const [rows, pendingCount] = await Promise.all([
      this.prisma.cashMovement.findMany({
        where,
        orderBy: [{ occurredAt: 'desc' }, { id: 'desc' }],
        take: 300,
        include: INCLUDE,
      }),
      this.prisma.cashMovement.count({
        where: { AND: [PENDING_WHERE, branch] },
      }),
    ]);
    const items = rows.map(item);
    // Stable: newest first within each state.
    items.sort((a, b) => ORDER[a.state] - ORDER[b.state]);
    return { items, pendingCount };
  }

  async review(user: AuthenticatedUser, id: string, dto: NoPinReviewDto) {
    const m = await this.prisma.cashMovement.findUnique({
      where: { id },
      include: INCLUDE,
    });
    const scope = this.scope(user);
    if (!m || !m.noPin || (scope && !scope.includes(m.shift.branchId))) {
      throw new NotFoundException({
        code: 'NOT_FOUND',
        message: 'Movement not found',
      });
    }
    if (m.review) {
      throw new ConflictException({
        code: 'ALREADY_REVIEWED',
        message: 'This movement was already reviewed',
      });
    }
    const note = dto.note?.trim() || null;
    await this.prisma.$transaction(async (tx) => {
      await tx.cashMovementReview.create({
        data: {
          movementId: id,
          outcome: dto.outcome,
          note,
          reviewedByStaffId: user.staffId,
          reviewedAt: this.clock.now(),
        },
      });
      await tx.auditLog.create({
        data: {
          id: uuidv7(),
          occurredAt: this.clock.now(),
          action: 'cash.movement_reviewed',
          branchId: m.shift.branchId,
          actorStaffId: user.staffId,
          entityType: 'cash_shift',
          entityId: m.shiftId,
          data: {
            movementId: id,
            outcome: dto.outcome,
            note,
            amountCents: m.amountCents,
            kind: m.kind,
            staffId: m.staffId,
          },
        },
      });
    });
    const done = await this.prisma.cashMovement.findUniqueOrThrow({
      where: { id },
      include: INCLUDE,
    });
    return item(done);
  }
}
