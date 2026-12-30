import { IsBoolean, IsOptional } from 'class-validator';

export class MarkTutorialDto {
  /** false shows the tutorial again. */
  @IsOptional()
  @IsBoolean()
  seen?: boolean;
}
