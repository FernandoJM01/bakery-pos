import { Type } from 'class-transformer';
import {
  IsBase64,
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
  ValidateIf,
  ValidateNested,
} from 'class-validator';

/** The ticket designs the owner can choose (M28). */
export const RECEIPT_DESIGNS = [
  'classic',
  'classic_saver',
  'modern',
  'artisan',
] as const;
export type ReceiptDesign = (typeof RECEIPT_DESIGNS)[number];

/** An 80 mm head prints 576 dots a line; a logo is at most this big. */
export const LOGO_MAX_WIDTH = 576;
export const LOGO_MAX_HEIGHT = 400;

export class ReceiptLogoDto {
  @IsInt()
  @Min(8)
  @Max(LOGO_MAX_WIDTH)
  width!: number;

  @IsInt()
  @Min(1)
  @Max(LOGO_MAX_HEIGHT)
  height!: number;

  /** 1 bit per dot, each row padded to whole bytes, base64. */
  @IsString()
  @IsBase64()
  @MaxLength(Math.ceil(((LOGO_MAX_WIDTH / 8) * LOGO_MAX_HEIGHT * 4) / 3) + 4)
  data!: string;
}

export class ReceiptSettingsDto {
  @IsIn(RECEIPT_DESIGNS)
  design!: ReceiptDesign;

  @IsString()
  @MaxLength(80)
  tradeName!: string;

  @IsString()
  @MaxLength(120)
  legalName!: string;

  @IsString()
  @MaxLength(13)
  rfc!: string;

  @IsString()
  @MaxLength(200)
  address!: string;

  @IsString()
  @MaxLength(30)
  phone!: string;

  @IsString()
  @MaxLength(160)
  footer!: string;

  @IsString()
  @MaxLength(300)
  qrUrl!: string;

  /** Null takes the logo away; left out keeps the one there is. */
  @IsOptional()
  @ValidateIf((_o, v) => v !== null)
  @ValidateNested()
  @Type(() => ReceiptLogoDto)
  logo?: ReceiptLogoDto | null;
}

/**
 * One branch's ticket (M28): its address and phone, and what it prints
 * differently from the company. A null field is "the same as the
 * company".
 */
export class BranchReceiptDto {
  @IsString()
  @MaxLength(300)
  address!: string;

  @IsString()
  @MaxLength(30)
  phone!: string;

  @ValidateIf((_o, v) => v !== null)
  @IsString()
  @MaxLength(80)
  tradeName!: string | null;

  @ValidateIf((_o, v) => v !== null)
  @IsString()
  @MaxLength(160)
  footer!: string | null;

  /** Design, QR and logo are the branch's own, not the company's. */
  @IsBoolean()
  ownStyle!: boolean;

  @IsIn(RECEIPT_DESIGNS)
  design!: ReceiptDesign;

  @IsString()
  @MaxLength(300)
  qrUrl!: string;

  /** Null takes the branch's logo away; left out keeps the one there is. */
  @IsOptional()
  @ValidateIf((_o, v) => v !== null)
  @ValidateNested()
  @Type(() => ReceiptLogoDto)
  logo?: ReceiptLogoDto | null;
}
