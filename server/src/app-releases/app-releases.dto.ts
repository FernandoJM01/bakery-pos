import { Type } from 'class-transformer';
import {
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { UPDATE_STATUSES, type UpdateStatus } from './app-releases.service';

export class UploadReleaseDto {
  @IsOptional()
  @IsString()
  @MaxLength(300)
  notes?: string;
}

export class SetReleaseActiveDto {
  @IsBoolean()
  active!: boolean;
}

export class CheckUpdateQueryDto {
  @Type(() => Number)
  @IsInt()
  @Min(0)
  @Max(999_999_999)
  versionCode!: number;
}

export class UpdateReportDto {
  @IsIn(UPDATE_STATUSES)
  status!: UpdateStatus;

  @IsInt()
  @Min(0)
  @Max(999_999_999)
  versionCode!: number;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  message?: string;
}
