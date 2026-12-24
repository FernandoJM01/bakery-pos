import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { APP_FILTER, APP_GUARD } from '@nestjs/core';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { LoggerModule } from 'nestjs-pino';
import { AppReleasesModule } from './app-releases/app-releases.module';
import { AuditModule } from './audit/audit.module';
import { AuthModule } from './auth/auth.module';
import { AuthGuard } from './auth/guards/auth.guard';
import { ClockModule } from './common/clock.module';
import { GlobalExceptionFilter } from './common/filters/http-exception.filter';
import { PermissionsGuard } from './common/guards/permissions.guard';
import { validateEnv } from './config/env.validation';
import { DevicesModule } from './devices/devices.module';
import { DeviceGuard } from './devices/guards/device.guard';
import { HealthModule } from './health/health.module';
import { PrismaModule } from './prisma/prisma.module';
import { BranchesModule } from './branches/branches.module';
import { StaffModule } from './staff/staff.module';
import { CatalogModule } from './catalog/catalog.module';
import { PhotosModule } from './photos/photos.module';
import { SyncModule } from './sync/sync.module';
import { SalesModule } from './sales/sales.module';
import { ShiftsModule } from './shifts/shifts.module';
import { OrdersModule } from './orders/orders.module';
import { OnboardingModule } from './onboarding/onboarding.module';
import { OvenModule } from './oven/oven.module';
import { ReceiptModule } from './receipt/receipt.module';
import { ReportsModule } from './reports/reports.module';
import { StockModule } from './stock/stock.module';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      validate: validateEnv,
    }),
    // Generous default: a branch's tills share one public IP. Login routes
    // set their own tighter limits with @Throttle.
    ThrottlerModule.forRoot([
      {
        ttl: 60000,
        limit: 600,
      },
    ]),
    LoggerModule.forRoot({
      pinoHttp: {
        redact: {
          paths: [
            'req.headers.authorization',
            'req.headers.cookie',
            'res.headers["set-cookie"]',
            'req.headers["x-device-token"]',
            'req.headers["x-approval-token"]',
            'req.body.pin',
            'req.body.password',
            'req.body.token',
            'req.body.deviceToken',
            'req.body.refreshToken',
            'req.body.approvalToken',
            'req.body.offlinePinVerifier',
          ],
          censor: '[REDACTED]',
        },
        level:
          process.env.NODE_ENV === 'test'
            ? 'silent'
            : (process.env.LOG_LEVEL ?? 'info'),
        // JSON logs everywhere except explicit local development; pino-pretty
        // is a devDependency and is not installed in staging or production.
        transport:
          process.env.NODE_ENV === 'development'
            ? { target: 'pino-pretty', options: { colorize: true } }
            : undefined,
      },
    }),
    ClockModule,
    PrismaModule,
    AuditModule,
    AuthModule,
    DevicesModule,
    BranchesModule,
    StaffModule,
    CatalogModule,
    PhotosModule,
    SyncModule,
    SalesModule,
    ShiftsModule,
    StockModule,
    OrdersModule,
    ReportsModule,
    OvenModule,
    ReceiptModule,
    AppReleasesModule,
    OnboardingModule,
    HealthModule,
  ],
  providers: [
    {
      provide: APP_GUARD,
      useClass: ThrottlerGuard,
    },
    {
      provide: APP_GUARD,
      useClass: AuthGuard,
    },
    {
      provide: APP_GUARD,
      useClass: DeviceGuard,
    },
    {
      provide: APP_GUARD,
      useClass: PermissionsGuard,
    },
    {
      provide: APP_FILTER,
      useClass: GlobalExceptionFilter,
    },
  ],
})
export class AppModule {}
