import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
  ValidateIf,
  ValidateNested,
} from 'class-validator';

export const LOCAL_DATE = /^\d{4}-\d{2}-\d{2}$/;
export const PICKUP_TIME = /^([01]\d|2[0-3]):[0-5]\d$/;
const OrNull = () => ValidateIf((_o, v) => v !== null && v !== undefined);

export class CustomersQueryDto {
  @IsOptional()
  @IsString()
  @MaxLength(60)
  q?: string;
}

export class CustomerDto {
  @IsString()
  @MinLength(1)
  @MaxLength(120)
  name!: string;

  @OrNull()
  @Matches(/^[0-9+ ]{7,20}$/)
  phone?: string | null;

  @OrNull()
  @Matches(/^[A-ZÑ&]{3,4}\d{6}[A-Z0-9]{3}$/)
  rfc?: string | null;

  @OrNull()
  @IsString()
  @MaxLength(500)
  notes?: string | null;
}

export class CustomerUpdateDto {
  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(120)
  name?: string;

  @OrNull()
  @Matches(/^[0-9+ ]{7,20}$/)
  phone?: string | null;

  @OrNull()
  @Matches(/^[A-ZÑ&]{3,4}\d{6}[A-Z0-9]{3}$/)
  rfc?: string | null;

  @OrNull()
  @IsString()
  @MaxLength(500)
  notes?: string | null;

  @IsOptional()
  isActive?: boolean;
}

export class OrderLineDto {
  @IsUUID()
  variantId!: string;

  @IsInt()
  @Min(1)
  @Max(9999)
  quantity!: number;
}

export class OrderFieldsDto {
  @IsInt()
  @Min(0)
  @Max(127)
  weekdays!: number;

  @Matches(LOCAL_DATE)
  startDate!: string;

  @OrNull()
  @Matches(LOCAL_DATE)
  endDate?: string | null;

  @Matches(PICKUP_TIME)
  pickupTime!: string;

  @IsIn(['CHARGE', 'NO_CHARGE'])
  missedRule!: 'CHARGE' | 'NO_CHARGE';

  @OrNull()
  @IsString()
  @MaxLength(500)
  note?: string | null;

  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(50)
  @ValidateNested({ each: true })
  @Type(() => OrderLineDto)
  lines!: OrderLineDto[];
}

export class OrderCreateDto extends OrderFieldsDto {
  @IsUUID()
  customerId!: string;

  @IsUUID()
  branchId!: string;

  @IsIn(['STANDING', 'ONE_OFF'])
  kind!: 'STANDING' | 'ONE_OFF';
}

export class OrderUpdateDto extends OrderFieldsDto {
  /** First day the change applies to (M26); earlier tickets keep theirs. */
  @IsOptional()
  @Matches(LOCAL_DATE)
  effectiveFrom?: string;
}

export class OrderEndDto {
  @IsOptional()
  @IsString()
  @MaxLength(200)
  reason?: string;
}

export class OrderPauseDto {
  @Matches(LOCAL_DATE)
  from!: string;

  @OrNull()
  @Matches(LOCAL_DATE)
  until?: string | null;
}

export class OrderSkipDto {
  @Matches(LOCAL_DATE)
  date!: string;
}

export class OrdersQueryDto {
  @IsOptional()
  @IsUUID()
  customerId?: string;

  @IsOptional()
  @IsUUID()
  branchId?: string;
}

export class PickListQueryDto {
  @IsUUID()
  branchId!: string;

  @Matches(LOCAL_DATE)
  date!: string;
}

/** `OrderPrepaidPayload`; the record id is the prepaid entry id. */
export class OrderPrepaidPayloadDto {
  @IsUUID()
  customerId!: string;

  @IsUUID()
  shiftId!: string;

  @IsInt()
  @Min(1)
  @Max(100_000_000)
  amountCents!: number;

  @IsUUID()
  staffId!: string;
}

/** How a payment taken in the back office came in (M28). */
export const PAYMENT_METHODS = ['CASH', 'TRANSFER', 'CARD'] as const;

export class CustomerPaymentDto {
  @IsInt()
  @Min(1)
  @Max(10_000_000)
  amountCents!: number;

  @IsIn(PAYMENT_METHODS)
  method!: (typeof PAYMENT_METHODS)[number];

  @IsOptional()
  @IsString()
  @MaxLength(120)
  note?: string;
}

// ── Till records (M33): customers and orders taken offline ─────────────

/** A ticket the till made for one day, so its pickup finds it. */
export class TillTicketIdDto {
  @Matches(LOCAL_DATE)
  dueDate!: string;

  @IsUUID()
  id!: string;
}

/** `CustomerCreatedPayload`: a customer added on a till. */
export class CustomerCreatedPayloadDto extends CustomerDto {
  @IsUUID()
  customerId!: string;

  @IsUUID()
  staffId!: string;
}

/** `CustomerUpdatedPayload`: a name or phone fixed on a till. */
export class CustomerUpdatedPayloadDto extends CustomerUpdateDto {
  @IsUUID()
  customerId!: string;

  @IsUUID()
  staffId!: string;
}

/** `OrderCreatedPayload`: a pedido taken on a till. */
export class OrderCreatedPayloadDto extends OrderFieldsDto {
  @IsUUID()
  orderId!: string;

  @IsUUID()
  customerId!: string;

  @IsIn(['STANDING', 'ONE_OFF'])
  kind!: 'STANDING' | 'ONE_OFF';

  @IsUUID()
  staffId!: string;

  @IsOptional()
  @IsArray()
  @ArrayMaxSize(10)
  @ValidateNested({ each: true })
  @Type(() => TillTicketIdDto)
  tickets?: TillTicketIdDto[];
}

export const ORDER_CHANGES = [
  'UPDATE',
  'SKIP',
  'UNSKIP',
  'PAUSE',
  'RESUME',
  'END',
] as const;

/** `OrderChangedPayload`: Cambiar pedido on a till. */
export class OrderChangedPayloadDto {
  @IsUUID()
  orderId!: string;

  @IsUUID()
  staffId!: string;

  @IsIn(ORDER_CHANGES)
  change!: (typeof ORDER_CHANGES)[number];

  /** UPDATE: the order as it is from `effectiveFrom` on. */
  @IsOptional()
  @ValidateNested()
  @Type(() => OrderUpdateDto)
  update?: OrderUpdateDto;

  /** SKIP, UNSKIP: the day. */
  @IsOptional()
  @Matches(LOCAL_DATE)
  date?: string;

  /** PAUSE: from, and until (none: until resumed). */
  @IsOptional()
  @ValidateNested()
  @Type(() => OrderPauseDto)
  pause?: OrderPauseDto;

  /** END: why. */
  @IsOptional()
  @IsString()
  @MaxLength(200)
  reason?: string;

  @IsOptional()
  @IsArray()
  @ArrayMaxSize(10)
  @ValidateNested({ each: true })
  @Type(() => TillTicketIdDto)
  tickets?: TillTicketIdDto[];
}
