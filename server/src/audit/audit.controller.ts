import { Controller, Get, Query } from '@nestjs/common';
import { RequirePermission } from '../common/decorators/require-permission.decorator';
import { AuditService } from './audit.service';
import {
  AuditSummaryQueryDto,
  ListAuditQueryDto,
} from './dto/list-audit-query.dto';

@Controller('audit-log')
export class AuditController {
  constructor(private readonly auditService: AuditService) {}

  @Get('summary')
  @RequirePermission('audit.view')
  async summary(@Query() query: AuditSummaryQueryDto) {
    return this.auditService.summary(query);
  }

  @Get()
  @RequirePermission('audit.view')
  async list(@Query() query: ListAuditQueryDto) {
    return this.auditService.list(query);
  }
}
