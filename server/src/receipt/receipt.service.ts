import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  type Branch,
  type BranchReceipt,
  Prisma,
  type ReceiptSettings,
} from '@prisma/client';
import { v7 as uuidv7 } from 'uuid';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { ClockService } from '../common/clock.service';
import { PrismaService } from '../prisma/prisma.service';
import {
  BranchReceiptDto,
  RECEIPT_DESIGNS,
  type ReceiptDesign,
  type ReceiptLogoDto,
  ReceiptSettingsDto,
} from './dto/receipt.dto';

const ID = 'default';

export interface ReceiptSettingsResponse {
  design: ReceiptDesign;
  tradeName: string;
  legalName: string;
  rfc: string;
  address: string;
  phone: string;
  footer: string;
  qrUrl: string;
  logo: ReceiptLogoDto | null;
  updatedAt: string | null;
}

/** One branch's ticket, for the back office (M28). */
export interface BranchReceiptResponse {
  branchId: string;
  name: string;
  address: string;
  phone: string;
  /** Null: the company's. */
  tradeName: string | null;
  footer: string | null;
  ownStyle: boolean;
  design: ReceiptDesign;
  qrUrl: string;
  logo: ReceiptLogoDto | null;
  /** The company's settings the branch takes what it doesn't set from. */
  company: ReceiptSettingsResponse;
}

function asDesign(d: string | null | undefined): ReceiptDesign | null {
  return RECEIPT_DESIGNS.includes(d as ReceiptDesign)
    ? (d as ReceiptDesign)
    : null;
}

/**
 * What a branch's tickets print (M28): its own address and phone, its own
 * name, footer, design, QR and logo where it has them, the company's for
 * the rest. `updatedAt` is the latest change of the three, so a till
 * fetches again when any of them changes; null while nothing at all was
 * set, so a till keeps what it has.
 */
export function resolve(
  company: ReceiptSettings | null,
  branch: Branch,
  own: BranchReceipt | null,
): ReceiptSettingsResponse {
  const base = format(company);
  const style = own?.ownStyle === true;
  const touched =
    company !== null ||
    own !== null ||
    !!branch.address?.trim() ||
    !!branch.phone?.trim();
  const latest = [company?.updatedAt, own?.updatedAt, branch.updatedAt]
    .filter((d): d is Date => d instanceof Date)
    .reduce((a, b) => (b > a ? b : a));
  return {
    ...base,
    tradeName: own?.tradeName ?? base.tradeName,
    footer: own?.footer ?? base.footer,
    design: style ? (asDesign(own?.design) ?? base.design) : base.design,
    qrUrl: style ? (own?.qrUrl ?? '') : base.qrUrl,
    logo: style ? ((own?.logo as ReceiptLogoDto | null) ?? null) : base.logo,
    address: branch.address ?? '',
    phone: branch.phone ?? '',
    updatedAt: touched ? latest.toISOString() : null,
  };
}

function assertLogo(logo: ReceiptLogoDto | null | undefined) {
  if (!logo) return;
  const want = logoBytes(logo.width, logo.height);
  if (Buffer.from(logo.data, 'base64').length !== want) {
    throw new BadRequestException({
      code: 'VALIDATION_FAILED',
      message: `The logo needs ${want} bytes for its size`,
    });
  }
}

/** The bytes a logo of this size must have: rows padded to whole bytes. */
export function logoBytes(width: number, height: number): number {
  return Math.ceil(width / 8) * height;
}

export function format(s: ReceiptSettings | null): ReceiptSettingsResponse {
  const design = RECEIPT_DESIGNS.includes(s?.design as ReceiptDesign)
    ? (s!.design as ReceiptDesign)
    : 'classic';
  return {
    design,
    tradeName: s?.tradeName ?? '',
    legalName: s?.legalName ?? '',
    rfc: s?.rfc ?? '',
    address: s?.address ?? '',
    phone: s?.phone ?? '',
    footer: s?.footer ?? '',
    qrUrl: s?.qrUrl ?? '',
    logo: (s?.logo as ReceiptLogoDto | null) ?? null,
    updatedAt: s?.updatedAt.toISOString() ?? null,
  };
}

@Injectable()
export class ReceiptService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ClockService,
  ) {}

  async get(): Promise<ReceiptSettingsResponse> {
    return format(
      await this.prisma.receiptSettings.findUnique({ where: { id: ID } }),
    );
  }

  async save(
    user: AuthenticatedUser,
    dto: ReceiptSettingsDto,
  ): Promise<ReceiptSettingsResponse> {
    assertLogo(dto.logo);
    const fields = {
      design: dto.design,
      tradeName: dto.tradeName.trim(),
      legalName: dto.legalName.trim(),
      rfc: dto.rfc.trim().toUpperCase(),
      address: dto.address.trim(),
      phone: dto.phone.trim(),
      footer: dto.footer.trim(),
      qrUrl: dto.qrUrl.trim(),
      updatedById: user.staffId,
      ...(dto.logo === undefined
        ? {}
        : {
            logo:
              dto.logo === null
                ? Prisma.DbNull
                : ({ ...dto.logo } as unknown as Prisma.InputJsonValue),
          }),
    };
    const saved = await this.prisma.$transaction(async (tx) => {
      const row = await tx.receiptSettings.upsert({
        where: { id: ID },
        create: { id: ID, ...fields },
        update: fields,
      });
      // The logo itself is left out of the log: only whether it changed.
      const logged: Record<string, unknown> = { ...dto };
      delete logged.logo;
      await tx.auditLog.create({
        data: {
          id: uuidv7(),
          occurredAt: this.clock.now(),
          action: 'settings.receipt_changed',
          actorStaffId: user.staffId,
          entityType: 'receipt_settings',
          entityId: ID,
          data: {
            ...(logged as Prisma.InputJsonObject),
            logo:
              dto.logo === undefined ? 'kept' : dto.logo ? 'new' : 'removed',
          },
        },
      });
      return row;
    });
    return format(saved);
  }

  /** What the tickets of a till in [branchId] print (M28). */
  async forBranch(branchId: string): Promise<ReceiptSettingsResponse> {
    const [company, branch, own] = await Promise.all([
      this.prisma.receiptSettings.findUnique({ where: { id: ID } }),
      this.prisma.branch.findUnique({ where: { id: branchId } }),
      this.prisma.branchReceipt.findUnique({ where: { branchId } }),
    ]);
    if (!branch) return format(company);
    return resolve(company, branch, own);
  }

  /** The owner sees every branch; a manager only theirs. */
  private assertBranch(user: AuthenticatedUser, branchId: string) {
    if (user.role !== 'OWNER' && !user.branchIds.includes(branchId)) {
      throw new ForbiddenException({
        code: 'PERMISSION_DENIED',
        message: 'You cannot change the ticket of this branch',
      });
    }
  }

  async getBranch(
    user: AuthenticatedUser,
    branchId: string,
  ): Promise<BranchReceiptResponse> {
    this.assertBranch(user, branchId);
    const [company, branch, own] = await Promise.all([
      this.prisma.receiptSettings.findUnique({ where: { id: ID } }),
      this.prisma.branch.findUnique({ where: { id: branchId } }),
      this.prisma.branchReceipt.findUnique({ where: { branchId } }),
    ]);
    if (!branch) {
      throw new NotFoundException({
        code: 'NOT_FOUND',
        message: 'Branch not found',
      });
    }
    const base = format(company);
    const style = own?.ownStyle === true;
    return {
      branchId: branch.id,
      name: branch.name,
      address: branch.address ?? '',
      phone: branch.phone ?? '',
      tradeName: own?.tradeName ?? null,
      footer: own?.footer ?? null,
      ownStyle: style,
      design: style ? (asDesign(own?.design) ?? base.design) : base.design,
      qrUrl: style ? (own?.qrUrl ?? '') : base.qrUrl,
      logo: style ? ((own?.logo as ReceiptLogoDto | null) ?? null) : base.logo,
      company: base,
    };
  }

  async saveBranch(
    user: AuthenticatedUser,
    branchId: string,
    dto: BranchReceiptDto,
  ): Promise<BranchReceiptResponse> {
    this.assertBranch(user, branchId);
    assertLogo(dto.logo);
    const exists = await this.prisma.branch.findUnique({
      where: { id: branchId },
    });
    if (!exists) {
      throw new NotFoundException({
        code: 'NOT_FOUND',
        message: 'Branch not found',
      });
    }
    const blankToNull = (v: string | null) =>
      v === null || v.trim() === '' ? null : v.trim();
    const fields = {
      tradeName: blankToNull(dto.tradeName),
      footer: blankToNull(dto.footer),
      ownStyle: dto.ownStyle,
      design: dto.design,
      qrUrl: dto.qrUrl.trim(),
      updatedById: user.staffId,
      ...(dto.logo === undefined
        ? {}
        : {
            logo:
              dto.logo === null
                ? Prisma.DbNull
                : ({ ...dto.logo } as unknown as Prisma.InputJsonValue),
          }),
    };
    await this.prisma.$transaction(async (tx) => {
      await tx.branch.update({
        where: { id: branchId },
        data: {
          address: dto.address.trim() || null,
          phone: dto.phone.trim() || null,
        },
      });
      await tx.branchReceipt.upsert({
        where: { branchId },
        create: { branchId, ...fields },
        update: fields,
      });
      const logged: Record<string, unknown> = { ...dto };
      delete logged.logo;
      await tx.auditLog.create({
        data: {
          id: uuidv7(),
          occurredAt: this.clock.now(),
          action: 'branch.ticket_changed',
          actorStaffId: user.staffId,
          branchId,
          entityType: 'branch',
          entityId: branchId,
          data: {
            ...(logged as Prisma.InputJsonObject),
            logo:
              dto.logo === undefined ? 'kept' : dto.logo ? 'new' : 'removed',
          },
        },
      });
    });
    return this.getBranch(user, branchId);
  }
}
