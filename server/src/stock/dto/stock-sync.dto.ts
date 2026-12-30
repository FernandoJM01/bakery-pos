import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsIn,
  IsInt,
  IsOptional,
  IsNumber,
  IsString,
  IsUUID,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
  ValidateNested,
} from 'class-validator';

export const WASTE_REASONS = [
  'BURNT',
  'EXPIRED',
  'DAMAGED',
  'UNSOLD',
  /** Bread the owner gives to an employee («Para empleado»). */
  'EMPLOYEE',
  /** Bread that came out wrong («Salió mal»). */
  'DEFECTIVE',
] as const;
export const LOCAL_DATE = /^\d{4}-\d{2}-\d{2}$/;

/** `StockProducedPayload`; the record id is the lot id. */
export class StockProducedPayloadDto {
  @IsUUID()
  variantId!: string;

  @IsInt()
  @Min(1)
  @Max(9999)
  quantity!: number;

  @Matches(LOCAL_DATE)
  producedOn!: string;

  @IsUUID()
  staffId!: string;

  /** The unit the baker counted in (M20); older tills send none. */
  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(30)
  unitName?: string | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(1000)
  unitPieces?: number | null;

  /** How many units; halves allowed (½ charola). */
  @IsOptional()
  @IsNumber()
  @Min(0.5)
  @Max(999)
  unitQty?: number | null;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  note?: string | null;
}

/** `StockProductionUndonePayload` (M20). */
export class StockProductionUndonePayloadDto {
  /** The `stock.produced` record (and lot) id. */
  @IsUUID()
  entryId!: string;

  /** The entry's variant and pieces, for the till's own view; checked. */
  @IsUUID()
  variantId!: string;

  @IsInt()
  @Min(1)
  @Max(9999)
  pieces!: number;

  @IsUUID()
  staffId!: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  reason?: string | null;
}

/** `StockWastedPayload` */
export class StockWastedPayloadDto {
  @IsUUID()
  variantId!: string;

  @IsInt()
  @Min(1)
  @Max(9999)
  quantity!: number;

  @IsIn(WASTE_REASONS)
  reason!: (typeof WASTE_REASONS)[number];

  @IsOptional()
  @IsUUID()
  lotId?: string | null;

  @IsUUID()
  staffId!: string;

  /** EMPLOYEE: the staff member who got the bread. */
  @IsOptional()
  @IsUUID()
  recipientStaffId?: string | null;

  /** EMPLOYEE: their name, or a name typed in («Otra persona»). */
  @IsOptional()
  @IsString()
  @MaxLength(60)
  recipientName?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  note?: string | null;

  /** The printed «Comprobante de merma» the line belongs to. */
  @IsOptional()
  @IsUUID()
  slipId?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(30)
  folio?: string | null;

  /** The manager or owner whose PIN allowed a big merma. */
  @IsOptional()
  @IsUUID()
  approvedBy?: string | null;
}

export class StockPackLineDto {
  @IsUUID()
  variantId!: string;

  @IsInt()
  @Min(1)
  @Max(9999)
  quantity!: number;
}

/**
 * `StockPackedPayload`: day-old pieces put in pan frío bags. The record id
 * is the bags' lot id. Pieces left over are sent as `stock.wasted`.
 */
export class StockPackedPayloadDto {
  @IsUUID()
  staffId!: string;

  /** The bag product's variant. */
  @IsUUID()
  packVariantId!: string;

  @IsInt()
  @Min(1)
  @Max(999)
  bags!: number;

  /** The day the bags are for, at the branch. */
  @Matches(LOCAL_DATE)
  producedOn!: string;

  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(500)
  @ValidateNested({ each: true })
  @Type(() => StockPackLineDto)
  lines!: StockPackLineDto[];
}

export class StockCountLineDto {
  @IsUUID()
  variantId!: string;

  @IsInt()
  @Min(0)
  @Max(999999)
  counted!: number;
}

/** `StockCountedPayload` */
export class StockCountedPayloadDto {
  @IsUUID()
  staffId!: string;

  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(500)
  @ValidateNested({ each: true })
  @Type(() => StockCountLineDto)
  lines!: StockCountLineDto[];
}
