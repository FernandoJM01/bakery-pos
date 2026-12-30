import { Module } from '@nestjs/common';
import { PrismaModule } from '../prisma/prisma.module';
import { ReportsController } from './reports.controller';
import { InsightsService } from './insights.service';
import { InventoryInsightsService } from './inventory-insights.service';
import { ReportsService } from './reports.service';

@Module({
  imports: [PrismaModule],
  controllers: [ReportsController],
  providers: [ReportsService, InsightsService, InventoryInsightsService],
})
export class ReportsModule {}
