import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Res,
  StreamableFile,
  UploadedFile,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { Throttle } from '@nestjs/throttler';
import type { Device } from '@prisma/client';
import type { Response } from 'express';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Public } from '../common/decorators/public.decorator';
import { RequirePermission } from '../common/decorators/require-permission.decorator';
import { CurrentDevice } from '../devices/decorators/current-device.decorator';
import { RequireDevice } from '../devices/decorators/require-device.decorator';
import {
  CheckUpdateQueryDto,
  SetReleaseActiveDto,
  UpdateReportDto,
  UploadReleaseDto,
} from './app-releases.dto';
import { OpenOnPublicEntry } from '../common/public-entry';
import { AppReleasesService, MAX_APK_BYTES } from './app-releases.service';

/** Back office (M30): the versions of the till app the tablets install. */
@Controller('app-releases')
export class AppReleasesController {
  constructor(private readonly releases: AppReleasesService) {}

  @Get()
  @RequirePermission('devices.manage')
  list() {
    return this.releases.list();
  }

  @Post()
  @HttpCode(HttpStatus.CREATED)
  @RequirePermission('devices.manage')
  @UseInterceptors(
    FileInterceptor('file', { limits: { fileSize: MAX_APK_BYTES, files: 1 } }),
  )
  upload(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UploadReleaseDto,
    @UploadedFile() file?: Express.Multer.File,
  ) {
    return this.releases.upload(user, file, dto.notes);
  }

  @Post(':releaseId/active')
  @HttpCode(HttpStatus.OK)
  @RequirePermission('devices.manage')
  setActive(
    @CurrentUser() user: AuthenticatedUser,
    @Param('releaseId', ParseUUIDPipe) id: string,
    @Body() dto: SetReleaseActiveDto,
  ) {
    return this.releases.setActive(user, id, dto.active);
  }
}

/** The till's side (M30): is there a newer version, the APK, how it went. */
@Controller('app-update')
export class AppUpdateController {
  constructor(private readonly releases: AppReleasesService) {}

  @Get()
  @Public()
  @RequireDevice()
  check(@Query() q: CheckUpdateQueryDto) {
    return this.releases.check(q.versionCode);
  }

  /**
   * The free download (any tablet or phone, no sign-in): the file alone does
   * nothing without an enrollment code from the owner, and tills still need
   * a place in the licence.
   */
  @Get('latest')
  @Public()
  @OpenOnPublicEntry()
  latest() {
    return this.releases.latest();
  }

  @Get('latest/caja.apk')
  @Public()
  @OpenOnPublicEntry()
  @Throttle({ default: { limit: 20, ttl: 60000 } })
  async latestApk(@Res({ passthrough: true }) res: Response) {
    const { release, stream } = await this.releases.latestApk();
    res.setHeader('Content-Length', String(release.sizeBytes));
    return new StreamableFile(stream, {
      type: 'application/vnd.android.package-archive',
      disposition: `attachment; filename="cowbread-caja-${release.versionName}.apk"`,
    });
  }

  @Get(':releaseId/apk')
  @Public()
  @RequireDevice()
  async apk(
    @Param('releaseId', ParseUUIDPipe) id: string,
    @Res({ passthrough: true }) res: Response,
  ) {
    const { release, stream } = await this.releases.apk(id);
    res.setHeader('Content-Length', String(release.sizeBytes));
    return new StreamableFile(stream, {
      type: 'application/vnd.android.package-archive',
      disposition: `attachment; filename="caja-${release.versionName}.apk"`,
    });
  }

  @Post('report')
  @HttpCode(HttpStatus.OK)
  @Public()
  @RequireDevice()
  report(@CurrentDevice() device: Device, @Body() dto: UpdateReportDto) {
    return this.releases.report(device, dto);
  }
}
