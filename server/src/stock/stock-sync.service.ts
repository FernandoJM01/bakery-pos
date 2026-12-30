import { Injectable } from '@nestjs/common';
import { Device, Prisma, StockEventKind } from '@prisma/client';
import { v7 as uuidv7 } from 'uuid';
import { ClockService } from '../common/clock.service';
import { localDay } from '../common/local-day';
import { PermissionKey } from '../common/permissions';
import { PrismaService } from '../prisma/prisma.service';
import { SyncRecordDto } from '../sync/dto/sync.dto';
import {
  findStaff,
  holds,
  inBranch,
  isRejection,
  parsePayload,
  Plan,
  rejected,
  Rejection,
  StaffWithBranches,
} from '../sync/sync-plan';
import {
  StockCountedPayloadDto,
  StockPackedPayloadDto,
  StockProducedPayloadDto,
  StockProductionUndonePayloadDto,
  StockWastedPayloadDto,
} from './dto/stock-sync.dto';
import { StockLedgerService } from './stock-ledger.service';

const DAY_MS = 86_400_000;

/** A baker may undo their own entry this long after making it (M20). */
export const PRODUCTION_UNDO_MS = 5 * 60_000;

/**
 * Sync handlers for what bakers and managers record on a device (M5 brief
 * 4). They work offline, so they arrive late and are checked again here.
 */
@Injectable()
export class StockSyncService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ClockService,
    private readonly ledger: StockLedgerService,
  ) {}

  /** The record's staff member, if they may do this in this branch. */
  private async staffFor(
    device: Device,
    record: SyncRecordDto,
    staffId: string,
    key: PermissionKey,
  ): Promise<StaffWithBranches | Rejection> {
    const occurredAt = new Date(record.occurredAt);
    if (occurredAt.getTime() > this.clock.now().getTime() + DAY_MS) {
      return rejected('occurredAt is more than a day in the future');
    }
    const staff = await findStaff(this.prisma, staffId);
    if (!staff) return rejected('Unknown staffId');
    if (!inBranch(staff, device.branchId)) {
      return rejected('Staff member is not assigned to this branch');
    }
    if (!(await holds(this.prisma, staff, key))) {
      return rejected(`Staff member lacks ${key}`);
    }
    return staff;
  }

  private audit(
    device: Device,
    record: SyncRecordDto,
    staffId: string,
    action: string,
    data: Prisma.InputJsonValue,
  ) {
    return {
      id: uuidv7(),
      occurredAt: new Date(record.occurredAt),
      action,
      branchId: device.branchId,
      deviceId: device.id,
      actorStaffId: staffId,
      entityType: 'stock',
      entityId: record.id,
      data,
    };
  }

  async planProduced(device: Device, record: SyncRecordDto): Promise<Plan> {
    const parsed = parsePayload(StockProducedPayloadDto, record.payload);
    if (isRejection(parsed)) return parsed;
    const p = parsed.value;
    const staff = await this.staffFor(
      device,
      record,
      p.staffId,
      'stock.production_entry',
    );
    if (isRejection(staff)) return staff;
    const variant = await this.prisma.productVariant.findUnique({
      where: { id: p.variantId },
    });
    if (!variant) return rejected('Unknown variantId');
    const unit = p.unitName?.trim() || null;
    let unitHalves: number | null = null;
    if (unit) {
      if (!p.unitPieces || !p.unitQty) {
        return rejected('unitName needs unitPieces and unitQty');
      }
      unitHalves = Math.round(p.unitQty * 2);
      if (Math.abs(unitHalves - p.unitQty * 2) > 1e-9) {
        return rejected('unitQty must be a whole or half number');
      }
      if ((unitHalves * p.unitPieces) / 2 !== p.quantity) {
        return rejected('quantity must be unitQty × unitPieces');
      }
    }

    return {
      ok: true,
      apply: async (tx) => {
        await this.ledger.lock(tx, device.branchId, p.variantId);
        await tx.productionEntry.create({
          data: {
            id: record.id,
            branchId: device.branchId,
            variantId: p.variantId,
            staffId: p.staffId,
            pieces: p.quantity,
            unitName: unit,
            unitPieces: unit ? p.unitPieces! : null,
            unitHalves,
            note: p.note?.trim() || null,
            occurredAt: new Date(record.occurredAt),
          },
        });
        await this.ledger.addLot(
          tx,
          {
            branchId: device.branchId,
            variantId: p.variantId,
            quantity: p.quantity,
            kind: StockEventKind.PRODUCTION,
            referenceType: 'lot',
            referenceId: record.id,
            staffId: p.staffId,
            occurredAt: new Date(record.occurredAt),
          },
          p.producedOn,
          record.id,
        );
        await tx.auditLog.create({
          data: this.audit(
            device,
            record,
            p.staffId,
            'stock.production_entered',
            {
              variantId: p.variantId,
              quantity: p.quantity,
              producedOn: p.producedOn,
            },
          ),
        });
      },
    };
  }

  /**
   * Takes back a production entry (M20): the baker who made it within
   * five minutes, or later anyone with `stock.count_adjust` giving a
   * reason. The pieces leave its lot first, then the oldest.
   */
  async planProductionUndone(
    device: Device,
    record: SyncRecordDto,
  ): Promise<Plan> {
    const parsed = parsePayload(
      StockProductionUndonePayloadDto,
      record.payload,
    );
    if (isRejection(parsed)) return parsed;
    const p = parsed.value;
    const staff = await this.staffFor(
      device,
      record,
      p.staffId,
      'stock.production_entry',
    );
    if (isRejection(staff)) return staff;
    const entry = await this.prisma.productionEntry.findUnique({
      where: { id: p.entryId },
    });
    if (!entry || entry.branchId !== device.branchId) {
      return rejected('Unknown production entry');
    }
    if (entry.variantId !== p.variantId || entry.pieces !== p.pieces) {
      return rejected('variantId and pieces must match the entry');
    }
    if (entry.undoneAt) return rejected('Production entry already undone');
    const occurredAt = new Date(record.occurredAt);
    const own =
      entry.staffId === p.staffId &&
      occurredAt.getTime() - entry.occurredAt.getTime() <= PRODUCTION_UNDO_MS;
    const reason = p.reason?.trim() || null;
    if (!own) {
      if (!(await holds(this.prisma, staff, 'stock.count_adjust'))) {
        return rejected(
          'Only the baker within 5 minutes, or a manager, may undo it',
        );
      }
      if (!reason) return rejected('A manager correction needs a reason');
    }

    return {
      ok: true,
      apply: async (tx) => {
        await this.ledger.lock(tx, device.branchId, entry.variantId);
        const updated = await tx.productionEntry.updateMany({
          where: { id: entry.id, undoneAt: null },
          data: {
            undoneAt: occurredAt,
            undoneByStaffId: p.staffId,
            undoReason: reason,
          },
        });
        if (updated.count === 0) return;
        const move = {
          branchId: device.branchId,
          variantId: entry.variantId,
          kind: StockEventKind.PRODUCTION,
          referenceType: 'production_undo',
          referenceId: entry.id,
          staffId: p.staffId,
          occurredAt,
        };
        // Its own lot first; what was already sold from it comes off the
        // oldest pieces left.
        const lot = await tx.stockLot.findUnique({ where: { id: entry.id } });
        const fromLot = Math.min(lot?.quantityLeft ?? 0, entry.pieces);
        if (fromLot > 0) {
          await this.ledger.take(
            tx,
            { ...move, quantity: fromLot },
            { lotId: entry.id },
          );
        }
        if (entry.pieces > fromLot) {
          await this.ledger.take(tx, {
            ...move,
            quantity: entry.pieces - fromLot,
          });
        }
        await tx.auditLog.create({
          data: this.audit(
            device,
            record,
            p.staffId,
            'stock.production_undone',
            {
              entryId: entry.id,
              variantId: entry.variantId,
              pieces: entry.pieces,
              reason,
              byOwner: own,
            },
          ),
        });
      },
    };
  }

  async planWasted(device: Device, record: SyncRecordDto): Promise<Plan> {
    const parsed = parsePayload(StockWastedPayloadDto, record.payload);
    if (isRejection(parsed)) return parsed;
    const p = parsed.value;
    const staff = await this.staffFor(device, record, p.staffId, 'stock.waste');
    if (isRejection(staff)) return staff;
    const variant = await this.prisma.productVariant.findUnique({
      where: { id: p.variantId },
    });
    if (!variant) return rejected('Unknown variantId');
    const occurredAt = new Date(record.occurredAt);

    return {
      ok: true,
      apply: async (tx) => {
        await this.ledger.lock(tx, device.branchId, p.variantId);
        await tx.stockWaste.create({
          data: {
            id: record.id,
            branchId: device.branchId,
            variantId: p.variantId,
            quantity: p.quantity,
            reason: p.reason,
            staffId: p.staffId,
            occurredAt,
            costCents: variant.costCents,
            priceCents: variant.priceCents,
            recipientStaffId: p.recipientStaffId ?? null,
            recipientName: p.recipientName?.trim() || null,
            note: p.note?.trim() || null,
            slipId: p.slipId ?? null,
            folio: p.folio ?? null,
            approvedBy: p.approvedBy ?? null,
          },
        });
        await this.ledger.take(
          tx,
          {
            branchId: device.branchId,
            variantId: p.variantId,
            quantity: p.quantity,
            kind: StockEventKind.WASTE,
            referenceType: 'waste',
            referenceId: record.id,
            staffId: p.staffId,
            occurredAt,
          },
          { lotId: p.lotId },
        );
        await tx.auditLog.create({
          data: this.audit(device, record, p.staffId, 'stock.waste_recorded', {
            variantId: p.variantId,
            quantity: p.quantity,
            reason: p.reason,
            ...(p.recipientName ? { recipient: p.recipientName } : {}),
            ...(p.folio ? { folio: p.folio } : {}),
            ...(p.approvedBy ? { approvedBy: p.approvedBy } : {}),
          }),
        });
      },
    };
  }

  /**
   * Pan frío bags: the pieces leave their lots (oldest first) and one lot
   * of bags, dated `producedOn`, comes in. The pieces must fill the bags
   * exactly; what is left over the till sends as merma.
   */
  async planPacked(device: Device, record: SyncRecordDto): Promise<Plan> {
    const parsed = parsePayload(StockPackedPayloadDto, record.payload);
    if (isRejection(parsed)) return parsed;
    const p = parsed.value;
    const staff = await this.staffFor(device, record, p.staffId, 'stock.waste');
    if (isRejection(staff)) return staff;
    const ids = p.lines.map((l) => l.variantId);
    if (new Set(ids).size !== ids.length) return rejected('A variant repeats');
    const bag = await this.prisma.productVariant.findUnique({
      where: { id: p.packVariantId },
      include: { product: true },
    });
    const size = bag?.product.packSize;
    if (!bag || !size) return rejected('packVariantId is not a bag');
    const pieces = await this.prisma.productVariant.findMany({
      where: { id: { in: ids } },
      include: { product: true },
    });
    if (pieces.length !== ids.length) return rejected('Unknown variantId');
    if (pieces.some((v) => v.product.packSize)) {
      return rejected('A bag cannot go in a bag');
    }
    const total = p.lines.reduce((a, l) => a + l.quantity, 0);
    if (total !== p.bags * size) {
      return rejected(`${p.bags} bags need ${p.bags * size} pieces`);
    }
    const occurredAt = new Date(record.occurredAt);
    const move = {
      branchId: device.branchId,
      referenceType: 'pack',
      referenceId: record.id,
      staffId: p.staffId,
      occurredAt,
    };

    return {
      ok: true,
      apply: async (tx) => {
        await tx.stockPack.create({
          data: {
            id: record.id,
            branchId: device.branchId,
            packVariantId: p.packVariantId,
            bags: p.bags,
            pieces: total,
            staffId: p.staffId,
            occurredAt,
          },
        });
        for (const l of [...p.lines].sort((a, b) =>
          a.variantId.localeCompare(b.variantId),
        )) {
          await this.ledger.lock(tx, device.branchId, l.variantId);
          await this.ledger.take(tx, {
            ...move,
            variantId: l.variantId,
            quantity: l.quantity,
            kind: StockEventKind.PACK_OUT,
          });
        }
        await this.ledger.lock(tx, device.branchId, p.packVariantId);
        await this.ledger.addLot(
          tx,
          {
            ...move,
            variantId: p.packVariantId,
            quantity: p.bags,
            kind: StockEventKind.PACK_IN,
          },
          p.producedOn,
          record.id,
        );
        await tx.auditLog.create({
          data: this.audit(device, record, p.staffId, 'stock.packed', {
            packVariantId: p.packVariantId,
            bags: p.bags,
            lines: p.lines.map((l) => ({
              variantId: l.variantId,
              quantity: l.quantity,
            })),
          }),
        });
      },
    };
  }

  async planCounted(device: Device, record: SyncRecordDto): Promise<Plan> {
    const parsed = parsePayload(StockCountedPayloadDto, record.payload);
    if (isRejection(parsed)) return parsed;
    const p = parsed.value;
    const staff = await this.staffFor(
      device,
      record,
      p.staffId,
      'stock.count_adjust',
    );
    if (isRejection(staff)) return staff;
    const ids = p.lines.map((l) => l.variantId);
    if (new Set(ids).size !== ids.length) {
      return rejected('A variant repeats');
    }
    const known = await this.prisma.productVariant.count({
      where: { id: { in: ids } },
    });
    if (known !== ids.length) return rejected('Unknown variantId');
    const branch = await this.prisma.branch.findUniqueOrThrow({
      where: { id: device.branchId },
    });
    const occurredAt = new Date(record.occurredAt);
    const today = localDay(occurredAt, branch.timezone);

    return {
      ok: true,
      apply: async (tx) => {
        await tx.stockCount.create({
          data: {
            id: record.id,
            branchId: device.branchId,
            staffId: p.staffId,
            occurredAt,
          },
        });
        for (const l of [...p.lines].sort((a, b) =>
          a.variantId.localeCompare(b.variantId),
        )) {
          await this.ledger.lock(tx, device.branchId, l.variantId);
          const expected = await this.ledger.onHand(
            tx,
            device.branchId,
            l.variantId,
          );
          await tx.stockCountLine.create({
            data: {
              countId: record.id,
              variantId: l.variantId,
              expected,
              counted: l.counted,
            },
          });
          const difference = l.counted - expected;
          if (difference === 0) continue;
          const move = {
            branchId: device.branchId,
            variantId: l.variantId,
            quantity: Math.abs(difference),
            kind: StockEventKind.COUNT_ADJUST,
            referenceType: 'count',
            referenceId: record.id,
            staffId: p.staffId,
            occurredAt,
          };
          if (difference < 0) await this.ledger.take(tx, move);
          else await this.ledger.raise(tx, move, today);
          await tx.auditLog.create({
            data: this.audit(
              device,
              record,
              p.staffId,
              'stock.count_adjusted',
              {
                variantId: l.variantId,
                expected,
                counted: l.counted,
                difference,
              },
            ),
          });
        }
      },
    };
  }
}
