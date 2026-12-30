import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';

const MAX_CENTS = 100_000_000;

export const DENOMINATIONS = [
  100000, 50000, 20000, 10000, 5000, 2000, 1000, 500, 200, 100, 50,
] as const;

export const MOVEMENT_REASONS = [
  'CHANGE_FUND',
  'SUPPLIER_PAYMENT',
  'BANK_DROP',
  'OTHER',
  // M27: what the cash went on, so a salida says more than "Otro".
  'PURCHASE',
  'PERSON_PAYMENT',
  'SAFE_DROP',
  'CHANGE_RETURN',
] as const;

/** Reasons that need the note: what was bought, or what happened. */
export const NOTE_REQUIRED_REASONS = ['OTHER', 'PURCHASE'] as const;

/** `CashCountRow` */
export class CashCountRowDto {
  @IsIn(DENOMINATIONS)
  denominationCents!: number;

  @IsInt()
  @Min(0)
  @Max(100000)
  quantity!: number;
}

/**
 * The count by denomination. Empty when the cashier typed the total instead
 * of counting bills and coins (M31): the amount field alone says it.
 */
function Count() {
  return (target: object, key: string) => {
    IsArray()(target, key);
    ArrayMinSize(0)(target, key);
    ArrayMaxSize(DENOMINATIONS.length)(target, key);
    ValidateNested({ each: true })(target, key);
    Type(() => CashCountRowDto)(target, key);
  };
}

/** `ShiftOpenedPayload`; the record id is the shift id. */
export class ShiftOpenedPayloadDto {
  @IsUUID()
  staffId!: string;

  @IsInt()
  @Min(0)
  @Max(MAX_CENTS)
  floatCents!: number;

  @Count()
  count!: CashCountRowDto[];
}

/** `CashMovementPayload`; the record id is the movement id. */
export class CashMovementPayloadDto {
  @IsUUID()
  shiftId!: string;

  @IsIn(['IN', 'OUT'])
  kind!: 'IN' | 'OUT';

  @IsInt()
  @Min(1)
  @Max(MAX_CENTS)
  amountCents!: number;

  @IsIn(MOVEMENT_REASONS)
  reason!: (typeof MOVEMENT_REASONS)[number];

  @IsOptional()
  @IsString()
  @MaxLength(120)
  note?: string | null;

  /** Who was paid (M27); required with `PERSON_PAYMENT`. */
  @IsOptional()
  @IsString()
  @MaxLength(80)
  payee?: string | null;

  @IsUUID()
  staffId!: string;

  @IsOptional()
  @IsUUID()
  approverStaffId?: string | null;

  /**
   * Caja sin PIN (30 Dec 2026): a cashier with `cash.open_shift` did it
   * without a manager's PIN, inside the owner's rules as the till had them.
   */
  @IsOptional()
  @IsBoolean()
  noPin?: boolean;

  /** Over the no-PIN limit with no manager there. */
  @IsOptional()
  @IsBoolean()
  urgent?: boolean;

  /** Why it could not wait; with `urgent`. */
  @IsOptional()
  @IsString()
  @MaxLength(200)
  urgentReason?: string | null;

  /** The «Comprobante de salida» it printed: S-<prefix>-000001. */
  @IsOptional()
  @IsString()
  @MaxLength(30)
  slipFolio?: string | null;
}

/** `ShiftClosedPayload` */
export class ShiftClosedPayloadDto {
  @IsUUID()
  shiftId!: string;

  @IsInt()
  @Min(1)
  @Max(9999)
  zNumber!: number;

  @IsUUID()
  staffId!: string;

  @Count()
  count!: CashCountRowDto[];

  @IsInt()
  @Min(0)
  @Max(MAX_CENTS)
  countedCents!: number;

  @IsInt()
  expectedCents!: number;

  @IsInt()
  varianceCents!: number;

  @IsBoolean()
  flagged!: boolean;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string | null;
}
