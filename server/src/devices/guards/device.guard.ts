import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Reflector } from '@nestjs/core';
import { Device, DeviceStatus, DeviceType } from '@prisma/client';
import { Request } from 'express';
import { ClockService } from '../../common/clock.service';
import { hashTokenWithPepper } from '../../common/crypto';
import {
  OPEN_ON_PUBLIC_ENTRY_KEY,
  isPublicEntry,
  publicEntryForbidden,
} from '../../common/public-entry';
import { PrismaService } from '../../prisma/prisma.service';
import { REQUIRE_DEVICE_KEY } from '../decorators/require-device.decorator';

export interface RequestWithDevice extends Request {
  device?: Device;
}

@Injectable()
export class DeviceGuard implements CanActivate {
  private readonly pepper: string;

  constructor(
    private readonly reflector: Reflector,
    private readonly prisma: PrismaService,
    private readonly clock: ClockService,
    config: ConfigService,
  ) {
    this.pepper = config.getOrThrow<string>('DEVICE_TOKEN_PEPPER');
  }

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const isDeviceRequired = this.reflector.getAllAndOverride<boolean>(
      REQUIRE_DEVICE_KEY,
      [context.getHandler(), context.getClass()],
    );

    const request = context.switchToHttp().getRequest<RequestWithDevice>();
    // The public entry (M31): a production phone's token on every route but
    // the few it needs before it has one.
    const publicEntry = isPublicEntry(request);
    if (publicEntry) {
      const open = this.reflector.getAllAndOverride<boolean>(
        OPEN_ON_PUBLIC_ENTRY_KEY,
        [context.getHandler(), context.getClass()],
      );
      if (open && !isDeviceRequired) return true;
    } else if (!isDeviceRequired) {
      return true;
    }

    const rawToken = request.headers['x-device-token'];
    const token = Array.isArray(rawToken) ? rawToken[0] : rawToken;

    if (!token) {
      throw new UnauthorizedException({
        code: 'DEVICE_UNKNOWN',
        message: 'Device token required',
      });
    }

    const tokenHash = hashTokenWithPepper(token, this.pepper);
    const device = await this.prisma.device.findUnique({
      where: { tokenHash },
    });

    if (!device) {
      throw new UnauthorizedException({
        code: 'DEVICE_UNKNOWN',
        message: 'Unknown device',
      });
    }

    if (device.status === DeviceStatus.REVOKED) {
      throw new UnauthorizedException({
        code: 'DEVICE_REVOKED',
        message: 'Device has been revoked',
      });
    }

    if (device.status !== DeviceStatus.ACTIVE) {
      throw new UnauthorizedException({
        code: 'DEVICE_UNKNOWN',
        message: 'Device is not active',
      });
    }

    if (publicEntry && device.type !== DeviceType.PRODUCTION) {
      throw publicEntryForbidden();
    }

    request.device = device;

    const now = this.clock.now();
    const pending = pendingHeader(request.headers['x-pending-records']);
    const stale =
      !device.lastSeenAt ||
      now.getTime() - device.lastSeenAt.getTime() >= 60000;
    const version = versionHeader(request.headers['x-app-version']);
    const newVersion = version !== null && version !== device.appVersion;
    if (
      stale ||
      newVersion ||
      (pending !== null && pending !== device.pendingRecords)
    ) {
      await this.prisma.device.update({
        where: { id: device.id },
        data: {
          lastSeenAt: now,
          ...(newVersion ? { appVersion: version } : {}),
          ...(pending === null
            ? {}
            : { pendingRecords: pending, pendingReportedAt: now }),
        },
      });
    }

    return true;
  }
}

/** The till's "X-Pending-Records" count (M29), or null when absent or odd. */
export function pendingHeader(v: string | string[] | undefined): number | null {
  const raw = Array.isArray(v) ? v[0] : v;
  if (raw === undefined || !/^\d{1,7}$/.test(raw.trim())) return null;
  return Number(raw.trim());
}

/** The till's "X-App-Version" (M30), like "1.0.3+7", or null when odd. */
export function versionHeader(v: string | string[] | undefined): string | null {
  const raw = (Array.isArray(v) ? v[0] : v)?.trim();
  if (!raw || !/^\d{1,4}\.\d{1,4}\.\d{1,4}\+\d{1,9}$/.test(raw)) return null;
  return raw;
}
