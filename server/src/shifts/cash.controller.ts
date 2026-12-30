import {
  Body,
  Controller,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Post,
  Put,
  Query,
} from '@nestjs/common';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Public } from '../common/decorators/public.decorator';
import { RequirePermission } from '../common/decorators/require-permission.decorator';
import { RequireDevice } from '../devices/decorators/require-device.decorator';
import { CashService } from './cash.service';
import {
  CashSettingsDto,
  NoPinQueryDto,
  NoPinReviewDto,
} from './dto/cash-settings.dto';

/** Caja sin PIN (30 Dec 2026): the owner's rules and their review. */
@Controller('cash')
export class CashController {
  constructor(private readonly cash: CashService) {}

  /** For the tills: the rules they count the no-PIN limit with offline. */
  @Get('settings')
  @Public()
  @RequireDevice()
  forTill() {
    return this.cash.settings();
  }

  /** For the back office's Administración › Caja. */
  @Get('settings/admin')
  @RequirePermission('settings.manage')
  forAdmin() {
    return this.cash.settings();
  }

  @Put('settings')
  @RequirePermission('settings.manage')
  save(@Body() dto: CashSettingsDto, @CurrentUser() user: AuthenticatedUser) {
    return this.cash.save(user, dto);
  }

  @Get('no-pin')
  @RequirePermission('reports.branch')
  noPin(@Query() q: NoPinQueryDto, @CurrentUser() user: AuthenticatedUser) {
    return this.cash.noPin(user, q);
  }

  @Post('no-pin/:movementId/review')
  @HttpCode(200)
  @RequirePermission('reports.branch')
  review(
    @Param('movementId', ParseUUIDPipe) id: string,
    @Body() dto: NoPinReviewDto,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.cash.review(user, id, dto);
  }
}
