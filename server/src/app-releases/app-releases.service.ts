import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
  OnModuleInit,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import type { AppRelease, Device } from '@prisma/client';
import { createHash } from 'crypto';
import { createReadStream, promises as fs } from 'fs';
import * as path from 'path';
import { v7 as uuidv7 } from 'uuid';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { ClockService } from '../common/clock.service';
import { PrismaService } from '../prisma/prisma.service';
import { apkInfo } from './apk';

/** The till app's Android package: no other APK is taken. */
export const TILL_PACKAGE = 'mx.bakerypos.bakery_pos';

/** An APK may be this big (a till APK is ~30–90 MB). */
export const MAX_APK_BYTES = 200 * 1024 * 1024;

export const UPDATE_STATUSES = [
  'downloading',
  'waiting',
  'installing',
  'installed',
  'failed',
] as const;
export type UpdateStatus = (typeof UPDATE_STATUSES)[number];

/** "1.0.3+7" from the till's X-App-Version header, as versionCode 7. */
export function versionCodeOf(
  appVersion: string | null | undefined,
): number | null {
  const m = /\+(\d{1,9})$/.exec(appVersion?.trim() ?? '');
  return m ? Number(m[1]) : null;
}

function serialize(r: AppRelease) {
  return {
    id: r.id,
    versionCode: r.versionCode,
    versionName: r.versionName,
    sizeBytes: r.sizeBytes,
    sha256: r.sha256,
    notes: r.notes,
    active: r.active,
    createdAt: r.createdAt.toISOString(),
  };
}

/**
 * Till app updates (M30). The owner uploads an APK in the back office; each
 * tablet asks whether there is a newer one, downloads it and, being its
 * own device owner, installs it with nobody at the screen.
 */
@Injectable()
export class AppReleasesService implements OnModuleInit {
  private readonly dir: string;

  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ClockService,
    config: ConfigService,
  ) {
    this.dir =
      config.get<string>('RELEASE_DIR') ??
      path.join(
        path.dirname(config.getOrThrow<string>('PHOTO_DIR')),
        'releases',
      );
  }

  async onModuleInit(): Promise<void> {
    await fs.mkdir(this.dir, { recursive: true });
    await fs.access(this.dir, fs.constants.W_OK);
  }

  fileFor(id: string): string {
    return path.join(this.dir, `${id}.apk`);
  }

  async upload(
    user: AuthenticatedUser,
    file: Express.Multer.File | undefined,
    notes: string | undefined,
  ) {
    const bad = (message: string) =>
      new BadRequestException({ code: 'VALIDATION_FAILED', message });
    if (!file?.buffer?.length) throw bad('An APK file is required');
    const info = apkInfo(file.buffer);
    if (!info) throw bad('The file is not an Android app (APK)');
    if (info.packageName !== TILL_PACKAGE) {
      throw bad(`The APK is ${info.packageName}, not the till app`);
    }
    const existing = await this.prisma.appRelease.findUnique({
      where: { versionCode: info.versionCode },
    });
    if (existing) {
      throw new ConflictException({
        code: 'RELEASE_EXISTS',
        message: `Version ${info.versionName} (${info.versionCode}) was already uploaded`,
      });
    }
    const id = uuidv7();
    const target = this.fileFor(id);
    await fs.writeFile(`${target}.part`, file.buffer);
    await fs.rename(`${target}.part`, target);
    const sha256 = createHash('sha256').update(file.buffer).digest('hex');
    const release = await this.prisma.$transaction(async (tx) => {
      const r = await tx.appRelease.create({
        data: {
          id,
          versionCode: info.versionCode,
          versionName: info.versionName.slice(0, 40),
          sizeBytes: file.buffer.length,
          sha256,
          notes: (notes ?? '').trim().slice(0, 300),
          createdById: user.staffId,
        },
      });
      await tx.auditLog.create({
        data: {
          id: uuidv7(),
          action: 'app.release_uploaded',
          actorStaffId: user.staffId,
          occurredAt: this.clock.now(),
          entityType: 'app_release',
          entityId: id,
          data: {
            versionCode: info.versionCode,
            versionName: info.versionName,
          },
        },
      });
      return r;
    });
    return serialize(release);
  }

  /** Versions, newest first, with the tablets on each and their progress. */
  async list() {
    const [releases, devices] = await Promise.all([
      this.prisma.appRelease.findMany({ orderBy: { versionCode: 'desc' } }),
      this.prisma.device.findMany({
        where: { status: 'ACTIVE' },
        include: { branch: { select: { name: true } } },
        orderBy: [{ branchId: 'asc' }, { name: 'asc' }],
      }),
    ]);
    const latest = releases.find((r) => r.active) ?? null;
    return {
      latest: latest ? serialize(latest) : null,
      releases: releases.map(serialize),
      devices: devices.map((d) => ({
        id: d.id,
        name: d.name,
        branchName: d.branch.name,
        appVersion: d.appVersion,
        versionCode: versionCodeOf(d.appVersion),
        upToDate:
          latest === null ||
          (versionCodeOf(d.appVersion) ?? 0) >= latest.versionCode,
        lastSeenAt: d.lastSeenAt?.toISOString() ?? null,
        updateStatus: d.updateStatus,
        updateMessage: d.updateMessage,
        updateVersionCode: d.updateVersionCode,
        updateReportedAt: d.updateReportedAt?.toISOString() ?? null,
      })),
    };
  }

  /** Stops offering a version; tablets that have it keep it. */
  async setActive(user: AuthenticatedUser, id: string, active: boolean) {
    const r = await this.prisma.appRelease.findUnique({ where: { id } });
    if (!r)
      throw new NotFoundException({
        code: 'NOT_FOUND',
        message: 'Unknown version',
      });
    const updated = await this.prisma.$transaction(async (tx) => {
      const u = await tx.appRelease.update({ where: { id }, data: { active } });
      await tx.auditLog.create({
        data: {
          id: uuidv7(),
          action: active ? 'app.release_restored' : 'app.release_withdrawn',
          actorStaffId: user.staffId,
          occurredAt: this.clock.now(),
          entityType: 'app_release',
          entityId: id,
          data: { versionCode: r.versionCode, versionName: r.versionName },
        },
      });
      return u;
    });
    return serialize(updated);
  }

  /** The newest version above the tablet's, or nothing. */
  async check(versionCode: number) {
    const r = await this.prisma.appRelease.findFirst({
      where: { active: true, versionCode: { gt: versionCode } },
      orderBy: { versionCode: 'desc' },
    });
    return { update: r ? serialize(r) : null };
  }

  /** The newest active version, for the free download page. */
  async latest() {
    const r = await this.prisma.appRelease.findFirst({
      where: { active: true },
      orderBy: { versionCode: 'desc' },
    });
    return {
      latest: r
        ? {
            versionName: r.versionName,
            versionCode: r.versionCode,
            sizeBytes: r.sizeBytes,
            sha256: r.sha256,
            createdAt: r.createdAt.toISOString(),
          }
        : null,
    };
  }

  async latestApk() {
    const r = await this.prisma.appRelease.findFirst({
      where: { active: true },
      orderBy: { versionCode: 'desc' },
    });
    if (!r) {
      throw new NotFoundException({
        code: 'NOT_FOUND',
        message: 'No version uploaded yet',
      });
    }
    return { release: r, stream: createReadStream(this.fileFor(r.id)) };
  }

  async apk(id: string) {
    const r = await this.prisma.appRelease.findUnique({ where: { id } });
    if (!r || !r.active) {
      throw new NotFoundException({
        code: 'NOT_FOUND',
        message: 'Unknown version',
      });
    }
    return { release: r, stream: createReadStream(this.fileFor(id)) };
  }

  async report(
    device: Device,
    dto: { status: UpdateStatus; versionCode: number; message?: string },
  ) {
    const now = this.clock.now();
    await this.prisma.device.update({
      where: { id: device.id },
      data: {
        updateStatus: dto.status,
        updateVersionCode: dto.versionCode,
        updateMessage: dto.message?.slice(0, 200) ?? null,
        updateReportedAt: now,
      },
    });
    if (dto.status === 'installed' || dto.status === 'failed') {
      await this.prisma.auditLog.create({
        data: {
          id: uuidv7(),
          action:
            dto.status === 'installed'
              ? 'app.update_installed'
              : 'app.update_failed',
          branchId: device.branchId,
          deviceId: device.id,
          occurredAt: now,
          entityType: 'device',
          entityId: device.id,
          data: { versionCode: dto.versionCode, message: dto.message ?? null },
        },
      });
    }
    return { ok: true };
  }
}
