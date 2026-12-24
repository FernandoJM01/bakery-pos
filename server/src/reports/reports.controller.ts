import { Controller, Get, Query, Res } from '@nestjs/common';
import type { Response } from 'express';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { RequirePermission } from '../common/decorators/require-permission.decorator';
import {
  DashboardQueryDto,
  ExportQueryDto,
  ProductionItemQueryDto,
  RangeExportQueryDto,
  RangeQueryDto,
  SalesExportQueryDto,
  SalesReportQueryDto,
} from './dto/reports.dto';
import {
  balancesTable,
  costsTable,
  countsTable,
  salesTable,
  stockTable,
  wasteTable,
} from './reports-export';
import { InsightsService } from './insights.service';
import { InventoryInsightsService } from './inventory-insights.service';
import { ReportsService } from './reports.service';
import { pdf, PdfTable } from './pdf';
import { csv, xlsx } from './xlsx';

const TYPES = {
  csv: 'text/csv; charset=utf-8',
  xlsx: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  pdf: 'application/pdf',
};

/** 2026-12-14 → 14/12/2026, as the business reads dates. */
const dmy = (d: string) => d.split('-').reverse().join('/');

@Controller('reports')
export class ReportsController {
  constructor(
    private readonly reports: ReportsService,
    private readonly insights: InsightsService,
    private readonly inventory: InventoryInsightsService,
  ) {}

  /** One table as the file asked for; a PDF also gets the letterhead. */
  private async send(
    res: Response,
    user: AuthenticatedUser,
    q: {
      format: 'csv' | 'xlsx' | 'pdf';
      from?: string;
      to?: string;
      branchId?: string;
    },
    name: string,
    title: string,
    table: PdfTable,
    details?: string[],
  ) {
    let body: Buffer;
    if (q.format === 'pdf') {
      const l = await this.reports.letterhead(user, q.branchId);
      body = pdf({
        title,
        details: details ?? [
          q.from && q.to && q.from !== q.to
            ? `Periodo: ${dmy(q.from)} – ${dmy(q.to)}`
            : `Fecha: ${dmy(q.to ?? '')}`,
          `Sucursal: ${l.branchName ?? 'Todas las sucursales'}`,
        ],
        footer: `Generado el ${l.generatedAt}${l.staffName ? ` por ${l.staffName}` : ''} · Cowbread POS`,
        letterhead: l.head,
        table,
      });
    } else {
      body =
        q.format === 'csv'
          ? csv(table.header, table.rows)
          : xlsx(name, table.header, table.rows);
    }
    res
      .status(200)
      .setHeader('Content-Type', TYPES[q.format])
      .setHeader(
        'Content-Disposition',
        `attachment; filename="${name}.${q.format}"`,
      )
      .send(body);
  }

  /** ¿Cómo vamos? (M28): today against a normal day, and what to look at. */
  @Get('pulse')
  @RequirePermission('reports.branch')
  pulse(@Query() q: DashboardQueryDto, @CurrentUser() user: AuthenticatedUser) {
    return this.insights.pulse(user, q);
  }

  /** Producción vs venta (M28), with how much to make tomorrow. */
  @Get('production')
  @RequirePermission('reports.branch')
  production(
    @Query() q: DashboardQueryDto,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.insights.production(user, q);
  }

  @Get('production/item')
  @RequirePermission('reports.branch')
  productionItem(
    @Query() q: ProductionItemQueryDto,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.insights.productionItem(user, q);
  }

  @Get('dashboard')
  @RequirePermission('reports.branch')
  dashboard(
    @Query() q: DashboardQueryDto,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.reports.dashboard(user, q);
  }

  @Get('sales')
  @RequirePermission('reports.branch')
  sales(
    @Query() q: SalesReportQueryDto,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.reports.sales(user, q);
  }

  @Get('sales/export')
  @RequirePermission('reports.branch')
  async salesExport(
    @Query() q: SalesExportQueryDto,
    @CurrentUser() user: AuthenticatedUser,
    @Res() res: Response,
  ) {
    const r = await this.reports.sales(user, q);
    await this.send(
      res,
      user,
      q,
      `ventas-${q.groupBy}-${q.from}-${q.to}`,
      'Reporte de ventas',
      salesTable(r),
    );
  }

  /** Merma (M29): what was thrown away, why, and against what was baked. */
  @Get('waste')
  @RequirePermission('reports.branch')
  waste(@Query() q: RangeQueryDto, @CurrentUser() user: AuthenticatedUser) {
    return this.inventory.waste(user, q);
  }

  /** Conteos (M29): each count line, what keeps failing, what nobody counts. */
  @Get('counts')
  @RequirePermission('reports.branch')
  counts(@Query() q: RangeQueryDto, @CurrentUser() user: AuthenticatedUser) {
    return this.inventory.counts(user, q);
  }

  @Get('stock')
  @RequirePermission('reports.branch')
  stock(@Query() q: RangeQueryDto, @CurrentUser() user: AuthenticatedUser) {
    return this.reports.stock(user, q);
  }

  @Get('stock/export')
  @RequirePermission('reports.branch')
  async stockExport(
    @Query() q: RangeExportQueryDto,
    @CurrentUser() user: AuthenticatedUser,
    @Res() res: Response,
  ) {
    const r = await this.reports.stock(user, q);
    await this.send(
      res,
      user,
      q,
      `inventario-${q.from}-${q.to}`,
      'Reporte de inventario',
      stockTable(r),
    );
  }

  @Get('waste/export')
  @RequirePermission('reports.branch')
  async wasteExport(
    @Query() q: RangeExportQueryDto,
    @CurrentUser() user: AuthenticatedUser,
    @Res() res: Response,
  ) {
    const r = await this.inventory.waste(user, q, 20_000);
    const l = await this.reports.letterhead(user, q.branchId);
    await this.send(
      res,
      user,
      q,
      `merma-${q.from}-${q.to}`,
      'Reporte de merma',
      wasteTable(r, l.timezone),
    );
  }

  @Get('counts/export')
  @RequirePermission('reports.branch')
  async countsExport(
    @Query() q: RangeExportQueryDto,
    @CurrentUser() user: AuthenticatedUser,
    @Res() res: Response,
  ) {
    const r = await this.inventory.counts(user, q, 20_000);
    const l = await this.reports.letterhead(user, q.branchId);
    await this.send(
      res,
      user,
      q,
      `conteos-${q.from}-${q.to}`,
      'Reporte de conteos',
      countsTable(r, l.timezone),
    );
  }

  /** Costos (M29): every active size with price, cost and margin. */
  @Get('costs/export')
  @RequirePermission('catalog.cost')
  async costsExport(
    @Query() q: ExportQueryDto,
    @CurrentUser() user: AuthenticatedUser,
    @Res() res: Response,
  ) {
    const r = await this.reports.costs();
    const l = await this.reports.letterhead(user);
    await this.send(
      res,
      user,
      q,
      `costos-${r.date}`,
      'Costos y márgenes',
      costsTable(r),
      [`Al ${l.generatedAt}`, 'Precio base de cada presentación'],
    );
  }

  @Get('orders')
  @RequirePermission('reports.branch')
  orders(@Query() q: RangeQueryDto, @CurrentUser() user: AuthenticatedUser) {
    return this.reports.orders(user, q);
  }

  /** Cobranza (M28): what is owed, since when, and what came in. */
  @Get('collections')
  @RequirePermission('reports.branch')
  collections(
    @Query() q: RangeQueryDto,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.reports.collections(user, q);
  }

  @Get('orders/export')
  @RequirePermission('reports.branch')
  async ordersExport(
    @Query() q: RangeExportQueryDto,
    @CurrentUser() user: AuthenticatedUser,
    @Res() res: Response,
  ) {
    const r = await this.reports.orders(user, q);
    await this.send(
      res,
      user,
      { ...q, from: undefined },
      `saldos-${q.to}`,
      'Saldos de clientes',
      balancesTable(r),
    );
  }
}
