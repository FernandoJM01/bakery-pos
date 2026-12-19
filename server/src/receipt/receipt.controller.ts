import { Body, Controller, Get, Put, Query, Res } from '@nestjs/common';
import type { Response } from 'express';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Public } from '../common/decorators/public.decorator';
import { RequirePermission } from '../common/decorators/require-permission.decorator';
import { RequireDevice } from '../devices/decorators/require-device.decorator';
import { ReceiptSettingsDto } from './dto/receipt.dto';
import { ReceiptService } from './receipt.service';

@Controller('receipt')
export class ReceiptController {
  constructor(private readonly receipt: ReceiptService) {}

  /**
   * For the tills: what their tickets print. With `since` (the
   * `updatedAt` a till already has) an unchanged ticket answers 204, so the
   * logo isn't sent again every sync.
   */
  @Get('settings')
  @Public()
  @RequireDevice()
  async forTill(
    @Query('since') since: string | undefined,
    @Res({ passthrough: true }) res: Response,
  ) {
    const s = await this.receipt.get();
    if (since && s.updatedAt && s.updatedAt === since) {
      res.status(204);
      return undefined;
    }
    return s;
  }

  /** For the back office's Ticket page. */
  @Get('settings/admin')
  @RequirePermission('settings.manage')
  forAdmin() {
    return this.receipt.get();
  }

  @Put('settings')
  @RequirePermission('settings.manage')
  save(
    @Body() dto: ReceiptSettingsDto,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.receipt.save(user, dto);
  }
}
