import {
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Query,
  Res,
} from '@nestjs/common';
import type { Response } from 'express';
import type { Device } from '@prisma/client';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { RequirePermission } from '../common/decorators/require-permission.decorator';
import { CurrentDevice } from '../devices/decorators/current-device.decorator';
import { RequireDevice } from '../devices/decorators/require-device.decorator';
import { csv, xlsx } from '../reports/xlsx';
import {
  SaleLookupQueryDto,
  SalesExportQueryDto,
  SalesQueryDto,
} from './dto/sales-query.dto';
import { SalesService } from './sales.service';

const EXPORT_TYPES = {
  csv: 'text/csv; charset=utf-8',
  xlsx: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
};

@Controller('sales')
export class SalesController {
  constructor(private readonly sales: SalesService) {}

  @Get()
  @RequirePermission('reports.branch')
  list(@Query() query: SalesQueryDto, @CurrentUser() user: AuthenticatedUser) {
    return this.sales.list(user, query);
  }

  @Get('export')
  @RequirePermission('reports.branch')
  async export(
    @Query() query: SalesExportQueryDto,
    @CurrentUser() user: AuthenticatedUser,
    @Res() res: Response,
  ) {
    const table = await this.sales.exportRows(user, query);
    const day = new Date().toISOString().slice(0, 10);
    const name = `ventas-${day}`;
    res
      .status(200)
      .setHeader('Content-Type', EXPORT_TYPES[query.format])
      .setHeader(
        'Content-Disposition',
        `attachment; filename="${name}.${query.format}"`,
      )
      .send(
        query.format === 'csv'
          ? csv(table.header, table.rows)
          : xlsx('Ventas', table.header, table.rows),
      );
  }

  @Get('lookup')
  @RequirePermission('sale.create')
  @RequireDevice()
  lookup(@Query() query: SaleLookupQueryDto, @CurrentDevice() device: Device) {
    return this.sales.lookup(device, query.folio);
  }

  @Get(':saleId')
  @RequirePermission('reports.branch')
  get(
    @Param('saleId', ParseUUIDPipe) saleId: string,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.sales.get(user, saleId);
  }
}
