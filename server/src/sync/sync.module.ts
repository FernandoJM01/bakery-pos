import { Module } from '@nestjs/common';
import { PrismaModule } from '../prisma/prisma.module';
import { OrdersModule } from '../orders/orders.module';
import { OrderSyncService } from '../orders/order-sync.service';
import { OvenSyncService } from '../oven/oven-sync.service';
import { SaleSyncService } from '../sales/sale-sync.service';
import { ShiftSyncService } from '../shifts/shift-sync.service';
import { StockLedgerService } from '../stock/stock-ledger.service';
import { StockSyncService } from '../stock/stock-sync.service';
import { SyncOverviewService } from './sync-overview.service';
import { CatalogFeedService } from './catalog-feed.service';
import { QuarantineService } from './quarantine.service';
import { SyncController } from './sync.controller';
import { SyncPushService } from './sync-push.service';

@Module({
  imports: [PrismaModule, OrdersModule],
  controllers: [SyncController],
  providers: [
    CatalogFeedService,
    SyncOverviewService,
    SyncPushService,
    SaleSyncService,
    ShiftSyncService,
    StockLedgerService,
    StockSyncService,
    OrderSyncService,
    OvenSyncService,
    QuarantineService,
  ],
})
export class SyncModule {}
