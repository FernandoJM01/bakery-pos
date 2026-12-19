import { Type } from 'class-transformer';
import {
  IsIn,
  IsInt,
  IsISO8601,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';

export const SALE_STATUS_GROUPS = ['completed', 'refunded', 'voided'] as const;
export type SaleStatusGroup = (typeof SALE_STATUS_GROUPS)[number];

export class SalesQueryDto {
  @IsOptional()
  @IsISO8601({ strict: true })
  from?: string;

  @IsOptional()
  @IsISO8601({ strict: true })
  to?: string;

  @IsOptional()
  @IsUUID()
  branchId?: string;

  @IsOptional()
  @IsUUID()
  deviceId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(30)
  folio?: string;

  /** Part of a folio or of a product name sold. */
  @IsOptional()
  @IsString()
  @MinLength(2)
  @MaxLength(60)
  q?: string;

  @IsOptional()
  @IsIn(SALE_STATUS_GROUPS)
  statusGroup?: SaleStatusGroup;

  @IsOptional()
  @IsString()
  cursor?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(200)
  limit?: number;
}

export class SalesExportQueryDto extends SalesQueryDto {
  @IsIn(['csv', 'xlsx'])
  format!: 'csv' | 'xlsx';
}

export class SaleLookupQueryDto {
  @IsString()
  @MinLength(1)
  @MaxLength(30)
  folio!: string;
}
