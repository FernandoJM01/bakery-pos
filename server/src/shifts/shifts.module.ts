import { Module } from '@nestjs/common';
import { PrismaModule } from '../prisma/prisma.module';
import { CashController } from './cash.controller';
import { CashService } from './cash.service';
import { ShiftsController } from './shifts.controller';
import { ShiftsService } from './shifts.service';

@Module({
  imports: [PrismaModule],
  controllers: [ShiftsController, CashController],
  providers: [ShiftsService, CashService],
})
export class ShiftsModule {}
