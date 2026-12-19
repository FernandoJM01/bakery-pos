import { BadRequestException, Injectable } from '@nestjs/common';
import { Prisma, type ReceiptSettings } from '@prisma/client';
import { v7 as uuidv7 } from 'uuid';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { ClockService } from '../common/clock.service';
import { PrismaService } from '../prisma/prisma.service';
import {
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
    if (dto.logo) {
      const want = logoBytes(dto.logo.width, dto.logo.height);
      if (Buffer.from(dto.logo.data, 'base64').length !== want) {
        throw new BadRequestException({
          code: 'VALIDATION_FAILED',
          message: `The logo needs ${want} bytes for its size`,
        });
      }
    }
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
}
