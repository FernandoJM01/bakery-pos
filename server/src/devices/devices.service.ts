import {
  BadRequestException,
  ConflictException,
  HttpException,
  HttpStatus,
  Injectable,
  Logger,
  NotFoundException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  Branch,
  Device,
  DeviceStatus,
  DeviceType,
  Prisma,
  Role,
} from '@prisma/client';
import { v7 as uuidv7 } from 'uuid';
import { AuditService } from '../audit/audit.service';
import { ClockService } from '../common/clock.service';
import {
  generateEnrollmentCode,
  generateToken,
  hashTokenWithPepper,
} from '../common/crypto';
import { ROLE_PERMISSIONS, permissionsOnDevice } from '../common/permissions';
import { SALE_SETTINGS } from '../sales/sale-settings';
import { License, readLicense } from '../license/license';
import { PrismaService } from '../prisma/prisma.service';
import { ActivateDeviceDto } from './dto/activate-device.dto';
import { publicEntryForbidden } from '../common/public-entry';
import { CreateDeviceDto } from './dto/create-device.dto';

export function serializeDevice(device: Device) {
  return {
    id: device.id,
    branchId: device.branchId,
    name: device.name,
    type: device.type,
    status: device.status,
    lastSeenAt: device.lastSeenAt ? device.lastSeenAt.toISOString() : null,
    appVersion: device.appVersion ?? null,
    createdAt: device.createdAt.toISOString(),
    revokedAt: device.revokedAt ? device.revokedAt.toISOString() : null,
    tillNumber: device.tillNumber ?? null,
    folioPrefix: device.folioPrefix ?? null,
  };
}

/** `<branch code>-<till number, 2 digits>`, for example `SUC1-02` (M3 brief 2). */
export function folioPrefixFor(branchCode: string, tillNumber: number): string {
  return `${branchCode}-${String(tillNumber).padStart(2, '0')}`;
}

/** The largest till number a branch can have; folios keep 2 digits. */
export const MAX_TILL_NUMBER = 99;

export function serializeBranch(branch: Branch) {
  return {
    id: branch.id,
    code: branch.code,
    name: branch.name,
    address: branch.address ?? null,
    timezone: branch.timezone,
    isActive: branch.isActive,
    createdAt: branch.createdAt.toISOString(),
    updatedAt: branch.updatedAt.toISOString(),
  };
}

@Injectable()
export class DevicesService {
  private readonly pepper: string;

  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    private readonly clock: ClockService,
    config: ConfigService,
  ) {
    this.pepper = config.getOrThrow<string>('DEVICE_TOKEN_PEPPER');
    this.license = readLicense(
      config.get?.<string>('POS_LICENSE'),
      config.get?.<string>('NODE_ENV') === 'production',
    );
    if (!this.license.valid && this.license.tills !== null) {
      this.logger.warn(
        `No valid licence (${this.license.problem}): allowing ${this.license.tills} till`,
      );
    }
  }

  private readonly license: License;
  private readonly logger = new Logger('License');

  /** The licence and how much of it is in use, for Dispositivos. */
  async licenseStatus() {
    const [tillsUsed, productionUsed] = await Promise.all([
      this.countInUse(DeviceType.TILL),
      this.countInUse(DeviceType.PRODUCTION),
    ]);
    return {
      valid: this.license.valid,
      problem: this.license.problem,
      customer: this.license.customer,
      tills: this.license.tills,
      tillsUsed,
      productionDevices: this.license.productionDevices,
      productionUsed,
    };
  }

  /** Devices of [type] that hold a place: active, or waiting for their code. */
  private countInUse(type: DeviceType, onlyActive = false, exceptId?: string) {
    return this.prisma.device.count({
      where: {
        type,
        status: onlyActive
          ? DeviceStatus.ACTIVE
          : { in: [DeviceStatus.PENDING, DeviceStatus.ACTIVE] },
        ...(exceptId ? { id: { not: exceptId } } : {}),
      },
    });
  }

  private limitFor(type: DeviceType): number | null {
    return type === DeviceType.TILL
      ? this.license.tills
      : this.license.productionDevices;
  }

  private licenseFull(type: DeviceType): never {
    throw new ConflictException({
      code: 'LICENSE_LIMIT',
      message:
        type === DeviceType.TILL
          ? 'The licence allows no more sales tills'
          : 'The licence allows no more production devices',
    });
  }

  async listDevices(branchId?: string) {
    const devices = await this.prisma.device.findMany({
      where: branchId ? { branchId } : {},
      orderBy: { createdAt: 'desc' },
    });
    return devices.map(serializeDevice);
  }

  async createDevice(dto: CreateDeviceDto, actorStaffId: string) {
    const branch = await this.prisma.branch.findUnique({
      where: { id: dto.branchId },
    });
    if (!branch || !branch.isActive) {
      throw new BadRequestException({
        code: 'VALIDATION_FAILED',
        message: 'Branch not found or inactive',
      });
    }

    // Licence: a new till needs a free place (revoking one frees it).
    const limit = this.limitFor(dto.type);
    if (limit !== null && (await this.countInUse(dto.type)) >= limit) {
      this.licenseFull(dto.type);
    }

    const enrollmentCode = generateEnrollmentCode();
    const enrollmentCodeHash = hashTokenWithPepper(enrollmentCode, this.pepper);
    const expiresAt = new Date(this.clock.now().getTime() + 30 * 60 * 1000);

    const device = await this.createNumbered({
      id: uuidv7(),
      branchId: dto.branchId,
      name: dto.name,
      type: dto.type,
      status: DeviceStatus.PENDING,
      enrollmentCodeHash,
      enrollmentExpiresAt: expiresAt,
      createdBy: actorStaffId,
      createdAt: this.clock.now(),
    });

    await this.audit.log({
      action: 'device.created',
      actorStaffId,
      branchId: dto.branchId,
      deviceId: device.id,
      entityType: 'device',
      entityId: device.id,
      data: { name: device.name, type: device.type },
    });

    return {
      device: serializeDevice(device),
      enrollmentCode,
      expiresAt: expiresAt.toISOString(),
    };
  }

  /**
   * Creates the device. A sales till gets the next till number of its
   * branch and its folio prefix from the database (migration
   * 20261102000000_sales). Two tills created at once collide on the unique
   * (branch, till number) and retry.
   */
  private async createNumbered(
    data: Prisma.DeviceUncheckedCreateInput,
  ): Promise<Device> {
    for (let attempt = 0; ; attempt++) {
      try {
        return await this.prisma.device.create({ data });
      } catch (e) {
        if (e instanceof Error && e.message.includes('TILL_LIMIT')) {
          throw new ConflictException({
            code: 'CONFLICT',
            message: `A branch can have at most ${MAX_TILL_NUMBER} sales tills`,
          });
        }
        const clash =
          e instanceof Prisma.PrismaClientKnownRequestError &&
          e.code === 'P2002';
        if (!clash || attempt >= 4) throw e;
      }
    }
  }

  async regenerateEnrollmentCode(deviceId: string) {
    const device = await this.prisma.device.findUnique({
      where: { id: deviceId },
    });
    if (!device) {
      throw new NotFoundException({
        code: 'NOT_FOUND',
        message: 'Device not found',
      });
    }

    if (device.status !== DeviceStatus.PENDING) {
      throw new ConflictException({
        code: 'CONFLICT',
        message: 'Device is not in PENDING status',
      });
    }

    const enrollmentCode = generateEnrollmentCode();
    const enrollmentCodeHash = hashTokenWithPepper(enrollmentCode, this.pepper);
    const expiresAt = new Date(this.clock.now().getTime() + 30 * 60 * 1000);

    const updated = await this.prisma.device.update({
      where: { id: deviceId },
      data: {
        enrollmentCodeHash,
        enrollmentExpiresAt: expiresAt,
      },
    });

    return {
      device: serializeDevice(updated),
      enrollmentCode,
      expiresAt: expiresAt.toISOString(),
    };
  }

  /**
   * [productionOnly]: the code came through the public entry (M31), where
   * only a production phone may enroll; a till's code is refused there
   * before it is used, so it still works over Tailscale.
   */
  async activateDevice(
    dto: ActivateDeviceDto,
    { productionOnly = false }: { productionOnly?: boolean } = {},
  ) {
    const codeHash = hashTokenWithPepper(dto.enrollmentCode, this.pepper);
    const device = await this.prisma.device.findFirst({
      where: {
        enrollmentCodeHash: codeHash,
        status: DeviceStatus.PENDING,
      },
      include: { branch: true },
    });

    const now = this.clock.now();
    if (
      !device ||
      !device.enrollmentExpiresAt ||
      device.enrollmentExpiresAt < now ||
      !device.branch.isActive
    ) {
      throw new HttpException(
        {
          code: 'DEVICE_CODE_INVALID',
          message: 'Enrollment code is invalid, used, or expired',
        },
        HttpStatus.GONE,
      );
    }

    if (productionOnly && device.type !== DeviceType.PRODUCTION) {
      throw publicEntryForbidden();
    }

    // Codes made before the licence was installed: still within it to start.
    const limit = this.limitFor(device.type);
    if (
      limit !== null &&
      (await this.countInUse(device.type, true, device.id)) >= limit
    ) {
      this.licenseFull(device.type);
    }

    const deviceToken = generateToken();
    const tokenHash = hashTokenWithPepper(deviceToken, this.pepper);

    const updated = await this.prisma.$transaction(async (tx) => {
      // Conditional on the code still being unused, so two concurrent
      // activations with one code cannot both succeed (single use, A7).
      const claimed = await tx.device.updateMany({
        where: {
          id: device.id,
          enrollmentCodeHash: codeHash,
          status: DeviceStatus.PENDING,
        },
        data: {
          status: DeviceStatus.ACTIVE,
          tokenHash,
          enrollmentCodeHash: null,
          enrollmentExpiresAt: null,
          appVersion: dto.appVersion,
          lastSeenAt: now,
        },
      });
      if (claimed.count !== 1) {
        throw new HttpException(
          {
            code: 'DEVICE_CODE_INVALID',
            message: 'Enrollment code is invalid, used, or expired',
          },
          HttpStatus.GONE,
        );
      }
      const d = await tx.device.findUniqueOrThrow({
        where: { id: device.id },
        include: { branch: true },
      });

      await tx.auditLog.create({
        data: {
          id: uuidv7(),
          action: 'device.activated',
          branchId: d.branchId,
          deviceId: d.id,
          occurredAt: now,
          entityType: 'device',
          entityId: d.id,
          data: { appVersion: dto.appVersion },
        },
      });

      return d;
    });

    return {
      device: serializeDevice(updated),
      deviceToken,
      branch: serializeBranch(updated.branch),
    };
  }

  async revokeDevice(deviceId: string, actorStaffId: string) {
    const device = await this.prisma.device.findUnique({
      where: { id: deviceId },
    });
    if (!device) {
      throw new NotFoundException({
        code: 'NOT_FOUND',
        message: 'Device not found',
      });
    }

    // Revoking twice must not move revokedAt or write a second audit row.
    if (device.status === DeviceStatus.REVOKED) {
      return serializeDevice(device);
    }

    const now = this.clock.now();
    const updated = await this.prisma.$transaction(async (tx) => {
      const d = await tx.device.update({
        where: { id: deviceId },
        data: {
          status: DeviceStatus.REVOKED,
          revokedAt: now,
        },
      });

      await tx.authSession.updateMany({
        where: { deviceId, revokedAt: null },
        data: { revokedAt: now },
      });

      await tx.auditLog.create({
        data: {
          id: uuidv7(),
          action: 'device.revoked',
          actorStaffId,
          branchId: d.branchId,
          deviceId: d.id,
          occurredAt: now,
          entityType: 'device',
          entityId: d.id,
          data: {},
        },
      });

      return d;
    });

    return serializeDevice(updated);
  }

  async getStaffBundle(device: Device) {
    const staff = await this.prisma.staff.findMany({
      where: {
        isActive: true,
        OR: [
          { role: Role.OWNER },
          { staffBranches: { some: { branchId: device.branchId } } },
        ],
      },
      select: {
        id: true,
        displayName: true,
        role: true,
        offlinePinVerifier: true,
        pinUpdatedAt: true,
      },
      orderBy: { displayName: 'asc' },
    });

    return {
      branchId: device.branchId,
      generatedAt: this.clock.now().toISOString(),
      folioPrefix: device.folioPrefix ?? null,
      saleSettings: { ...SALE_SETTINGS },
      staff: staff.map((s) => ({
        id: s.id,
        displayName: s.displayName,
        role: s.role,
        offlinePinVerifier: s.offlinePinVerifier,
        pinUpdatedAt: s.pinUpdatedAt.toISOString(),
      })),
      // A production station only offers production, whoever signs in.
      roles: {
        OWNER: permissionsOnDevice(ROLE_PERMISSIONS.OWNER, device.type),
        BRANCH_MANAGER: permissionsOnDevice(
          ROLE_PERMISSIONS.BRANCH_MANAGER,
          device.type,
        ),
        CASHIER: permissionsOnDevice(ROLE_PERMISSIONS.CASHIER, device.type),
        BAKER: permissionsOnDevice(ROLE_PERMISSIONS.BAKER, device.type),
      },
      deviceType: device.type,
    };
  }
}
