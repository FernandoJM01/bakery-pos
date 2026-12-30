import {
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

/** `CashSettingsInput`: what the owner sets in Administración › Caja. */
export class CashSettingsDto {
  @IsBoolean()
  cashInNoPin!: boolean;

  /** 0 turns no-PIN salidas off; up to $100,000.00 a shift. */
  @IsInt()
  @Min(0)
  @Max(10_000_000)
  cashOutNoPinLimitCents!: number;

  @IsBoolean()
  safeDropNoPin!: boolean;

  @IsBoolean()
  bankDropNoPin!: boolean;

  @IsBoolean()
  allowUrgent!: boolean;

  @IsInt()
  @Min(0)
  @Max(10_000)
  mermaPieceLimit!: number;

  @IsInt()
  @Min(0)
  @Max(10_000_000)
  mermaValueLimitCents!: number;
}

export const NO_PIN_OUTCOMES = ['REVIEWED', 'UNAUTHORIZED'] as const;
export type NoPinOutcome = (typeof NO_PIN_OUTCOMES)[number];

/** `NoPinReviewInput` */
export class NoPinReviewDto {
  @IsIn(NO_PIN_OUTCOMES)
  outcome!: NoPinOutcome;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string;
}

export class NoPinQueryDto {
  @IsOptional()
  @IsUUID()
  branchId?: string;

  /** `pending`: still to review (the default); `all`: reviewed too. */
  @IsOptional()
  @IsIn(['pending', 'all'])
  status?: 'pending' | 'all';
}
