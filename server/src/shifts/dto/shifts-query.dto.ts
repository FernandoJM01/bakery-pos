import { Transform, Type } from 'class-transformer';
import {
  IsBoolean,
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

export class ShiftsQueryDto {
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
  @Transform(({ value }) =>
    value === 'true' ? true : value === 'false' ? false : (value as unknown),
  )
  @IsBoolean()
  flagged?: boolean;

  /** M24: open or closed shifts only. */
  @IsOptional()
  @IsIn(['OPEN', 'CLOSED'])
  status?: 'OPEN' | 'CLOSED';

  /** M24: differences to review (`pending`) or already reviewed (`done`). */
  @IsOptional()
  @IsIn(['pending', 'done'])
  review?: 'pending' | 'done';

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

export class ShiftNoteDto {
  @IsString()
  @MinLength(1)
  @MaxLength(500)
  note!: string;
}

export const REVIEW_REASONS = [
  'COUNT_ERROR',
  'WRONG_CHANGE',
  'UNRECORDED_WITHDRAWAL',
  'OTHER',
] as const;
export type ReviewReason = (typeof REVIEW_REASONS)[number];

export class ShiftReviewDto {
  @IsIn(REVIEW_REASONS)
  reason!: ReviewReason;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string;

  @IsOptional()
  @IsBoolean()
  chargeToStaff?: boolean;
}
