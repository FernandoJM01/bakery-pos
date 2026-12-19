import {
  Body,
  Controller,
  HttpCode,
  HttpStatus,
  Post,
  Req,
  Res,
  UnauthorizedException,
} from '@nestjs/common';
import { Throttle } from '@nestjs/throttler';
import type { Device } from '@prisma/client';
import type { Request, Response } from 'express';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Public } from '../common/decorators/public.decorator';
import { RequirePermission } from '../common/decorators/require-permission.decorator';
import { AUTHENTICATED } from '../common/permissions';
import { CurrentDevice } from '../devices/decorators/current-device.decorator';
import { RequireDevice } from '../devices/decorators/require-device.decorator';
import { ApprovalService } from './approval.service';
import { AuthService } from './auth.service';
import { ApprovalDto } from './dto/approval.dto';
import { PasswordLoginDto } from './dto/password-login.dto';
import { PinLoginDto } from './dto/pin-login.dto';
import { RefreshDto } from './dto/refresh.dto';
import { WebLoginDto } from './dto/web-login.dto';
import {
  assertBackofficeClient,
  clearSessionCookie,
  readSessionCookie,
  setSessionCookie,
} from './web-session-cookie';
import type { AuthenticatedUser } from './interfaces/auth.interface';

@Controller('auth')
export class AuthController {
  constructor(
    private readonly authService: AuthService,
    private readonly approvalService: ApprovalService,
  ) {}

  @Post('password-login')
  @Public()
  @HttpCode(HttpStatus.OK)
  @Throttle({ default: { limit: 30, ttl: 60000 } })
  async passwordLogin(@Body() dto: PasswordLoginDto) {
    return this.authService.passwordLogin(dto);
  }

  @Post('pin-login')
  @Public()
  @RequireDevice()
  @HttpCode(HttpStatus.OK)
  @Throttle({ default: { limit: 30, ttl: 60000 } })
  async pinLogin(@Body() dto: PinLoginDto, @CurrentDevice() device: Device) {
    return this.authService.pinLogin(dto, device);
  }

  @Post('refresh')
  @Public()
  @Throttle({ default: { limit: 60, ttl: 60000 } })
  @HttpCode(HttpStatus.OK)
  async refresh(@Body() dto: RefreshDto) {
    const r = await this.authService.refreshToken(dto.refreshToken);
    return {
      accessToken: r.accessToken,
      accessTokenExpiresAt: r.accessTokenExpiresAt,
      refreshToken: r.refreshToken,
      refreshTokenExpiresAt: r.refreshTokenExpiresAt,
    };
  }

  // ── Back office in a browser: the session lives in an HttpOnly cookie ──

  @Post('web/login')
  @Public()
  @HttpCode(HttpStatus.OK)
  @Throttle({ default: { limit: 30, ttl: 60000 } })
  async webLogin(
    @Body() dto: WebLoginDto,
    @Req() req: Request,
    @Res({ passthrough: true }) res: Response,
  ) {
    assertBackofficeClient(req);
    const { remember, ...credentials } = dto;
    const r = await this.authService.webLogin(credentials, remember === true);
    setSessionCookie(
      req,
      res,
      r.refreshToken,
      r.body.remember,
      new Date(r.body.sessionExpiresAt),
    );
    return r.body;
  }

  @Post('web/refresh')
  @Public()
  @HttpCode(HttpStatus.OK)
  @Throttle({ default: { limit: 60, ttl: 60000 } })
  async webRefresh(
    @Req() req: Request,
    @Res({ passthrough: true }) res: Response,
  ) {
    assertBackofficeClient(req);
    const raw = readSessionCookie(req);
    try {
      if (!raw) {
        throw new UnauthorizedException({
          code: 'AUTH_REFRESH_INVALID',
          message: 'No session',
        });
      }
      const r = await this.authService.webRefresh(raw);
      setSessionCookie(
        req,
        res,
        r.refreshToken,
        r.body.remember,
        new Date(r.body.sessionExpiresAt),
      );
      return r.body;
    } catch (e) {
      if (e instanceof UnauthorizedException) clearSessionCookie(req, res);
      throw e;
    }
  }

  @Post('web/logout')
  @Public()
  @HttpCode(HttpStatus.NO_CONTENT)
  @Throttle({ default: { limit: 30, ttl: 60000 } })
  async webLogout(
    @Req() req: Request,
    @Res({ passthrough: true }) res: Response,
  ): Promise<void> {
    assertBackofficeClient(req);
    await this.authService.webLogout(readSessionCookie(req));
    clearSessionCookie(req, res);
  }

  @Post('logout')
  @RequirePermission(AUTHENTICATED)
  @HttpCode(HttpStatus.NO_CONTENT)
  async logout(@CurrentUser() user: AuthenticatedUser): Promise<void> {
    await this.authService.logout(user);
  }

  @Post('approvals')
  @RequirePermission(AUTHENTICATED)
  @RequireDevice()
  @Throttle({ default: { limit: 30, ttl: 60000 } })
  @HttpCode(HttpStatus.CREATED)
  async createApproval(
    @Body() dto: ApprovalDto,
    @CurrentUser() user: AuthenticatedUser,
    @CurrentDevice() device: Device,
  ) {
    return this.approvalService.createApproval(dto, user, device);
  }
}
