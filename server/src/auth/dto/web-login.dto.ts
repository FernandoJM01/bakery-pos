import { IsBoolean, IsOptional } from 'class-validator';
import { PasswordLoginDto } from './password-login.dto';

export class WebLoginDto extends PasswordLoginDto {
  /** "Mantener sesión iniciada". */
  @IsOptional()
  @IsBoolean()
  remember?: boolean;
}
