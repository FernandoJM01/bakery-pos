import { Module } from '@nestjs/common';
import { DevicesModule } from '../devices/devices.module';
import {
  AppReleasesController,
  AppUpdateController,
} from './app-releases.controller';
import { AppReleasesService } from './app-releases.service';

@Module({
  imports: [DevicesModule],
  controllers: [AppReleasesController, AppUpdateController],
  providers: [AppReleasesService],
})
export class AppReleasesModule {}
