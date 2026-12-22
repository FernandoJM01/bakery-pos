import { plainToInstance } from 'class-transformer';
import {
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsString,
  validateSync,
} from 'class-validator';

export class EnvironmentVariables {
  @IsNotEmpty({ message: 'DATABASE_URL is required' })
  @IsString()
  DATABASE_URL!: string;

  // Only the Prisma CLI (migrate) uses this; the running server connects as
  // pos_app and must not be given the admin credentials.
  @IsOptional()
  @IsString()
  MIGRATION_DATABASE_URL?: string;

  @IsNotEmpty({ message: 'JWT_SECRET is required' })
  @IsString()
  JWT_SECRET!: string;

  @IsNotEmpty({ message: 'DEVICE_TOKEN_PEPPER is required' })
  @IsString()
  DEVICE_TOKEN_PEPPER!: string;

  // Folder for product photos (a Docker volume in deploy/). Created at start
  // if missing; the server refuses to start if it cannot write there.
  @IsNotEmpty({ message: 'PHOTO_DIR is required' })
  @IsString()
  PHOTO_DIR!: string;

  /** Where till app updates (APKs) are kept (M30); next to PHOTO_DIR by default. */
  @IsOptional()
  @IsString()
  RELEASE_DIR?: string;

  /** The signed licence (src/license); without it production allows one till. */
  @IsOptional()
  @IsString()
  POS_LICENSE?: string;

  @IsOptional()
  @IsString()
  NODE_ENV?: string = 'development';

  @IsOptional()
  @IsNumber()
  PORT?: number = 3000;

  @IsOptional()
  @IsString()
  APP_VERSION?: string = '0.1.0-m1';

  @IsOptional()
  @IsString()
  LOG_LEVEL?: string = 'info';

  @IsOptional()
  @IsString()
  TRUST_PROXY?: string;

  // Comma-separated origins allowed by CORS; empty means same-origin only.
  @IsOptional()
  @IsString()
  BACKOFFICE_ORIGIN?: string;

  // 'false' allows plain HTTP in production, for LAN testing only.
  @IsOptional()
  @IsString()
  REQUIRE_HTTPS?: string;
}

export function validateEnv(config: Record<string, unknown>) {
  const validatedConfig = plainToInstance(EnvironmentVariables, config, {
    enableImplicitConversion: true,
  });
  const errors = validateSync(validatedConfig, {
    skipMissingProperties: false,
  });

  if (errors.length > 0) {
    const missingKeys = errors.map((err) => err.property).join(', ');
    throw new Error(
      `Server refuses to start: required environment variable(s) missing or invalid: ${missingKeys}`,
    );
  }

  if (validatedConfig.NODE_ENV === 'production') {
    const invalidSecrets: string[] = [];
    if (validatedConfig.JWT_SECRET.length < 32) {
      invalidSecrets.push('JWT_SECRET (min 32 chars in production)');
    }
    if (validatedConfig.DEVICE_TOKEN_PEPPER.length < 32) {
      invalidSecrets.push('DEVICE_TOKEN_PEPPER (min 32 chars in production)');
    }
    if (
      validatedConfig.REQUIRE_HTTPS !== 'false' &&
      !validatedConfig.TRUST_PROXY
    ) {
      invalidSecrets.push(
        'TRUST_PROXY (HTTPS is required in production and arrives through a proxy)',
      );
    }
    if (invalidSecrets.length > 0) {
      throw new Error(
        `Server refuses to start: required environment variable(s) missing or invalid: ${invalidSecrets.join(', ')}`,
      );
    }
  }

  return validatedConfig;
}
