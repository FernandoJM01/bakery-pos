import { Body, Controller, Get, Param, Put } from '@nestjs/common';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { RequirePermission } from '../common/decorators/require-permission.decorator';
import { AUTHENTICATED } from '../common/permissions';
import { MarkTutorialDto } from './onboarding.dto';
import { OnboardingService } from './onboarding.service';

@Controller()
export class OnboardingController {
  constructor(private readonly onboarding: OnboardingService) {}

  /** The tutorials this person has seen, on any tablet or browser. */
  @Get('me/tutorials')
  @RequirePermission(AUTHENTICATED)
  async seen(@CurrentUser() user: AuthenticatedUser) {
    return { seen: await this.onboarding.seen(user.staffId) };
  }

  @Put('me/tutorials/:key')
  @RequirePermission(AUTHENTICATED)
  async mark(
    @CurrentUser() user: AuthenticatedUser,
    @Param('key') key: string,
    @Body() dto: MarkTutorialDto,
  ) {
    return {
      seen: await this.onboarding.mark(user.staffId, key, dto.seen ?? true),
    };
  }

  /** "Pon en marcha tu panadería": what is already set up. */
  @Get('setup-status')
  @RequirePermission('settings.manage')
  async setup(@CurrentUser() user: AuthenticatedUser) {
    return this.onboarding.setup(user.staffId);
  }
}
