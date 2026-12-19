import { ForbiddenException } from '@nestjs/common';
import type { CookieOptions, Request, Response } from 'express';

/** The back office session cookie (refresh token only, never readable by JS). */
export const SESSION_COOKIE = 'bp_session';

/** Sent only to the cookie endpoints, never with other API calls. */
export const SESSION_COOKIE_PATH = '/v1/auth/web';

/** The value the back office sends in X-Requested-With. */
export const CLIENT_HEADER_VALUE = 'BakeryPOS';

/**
 * Cookie requests must carry `X-Requested-With: BakeryPOS`. Browsers do not
 * let a page on another site add that header without a CORS preflight,
 * which the API refuses, so together with SameSite=Strict a forged request
 * from elsewhere cannot use the cookie.
 */
export function assertBackofficeClient(req: Request): void {
  if (req.get('x-requested-with') !== CLIENT_HEADER_VALUE) {
    throw new ForbiddenException({
      code: 'AUTH_CLIENT_REQUIRED',
      message: 'X-Requested-With header required',
    });
  }
}

/** The raw cookie value, read without a cookie parser. */
export function readSessionCookie(req: Request): string | undefined {
  const header = req.headers.cookie;
  if (!header) return undefined;
  for (const part of header.split(';')) {
    const eq = part.indexOf('=');
    if (eq < 0) continue;
    if (part.slice(0, eq).trim() !== SESSION_COOKIE) continue;
    const value = part.slice(eq + 1).trim();
    return value === '' ? undefined : decodeURIComponent(value);
  }
  return undefined;
}

/**
 * Secure whenever the request came over HTTPS (Tailscale, or nginx with
 * TRUST_PROXY). Plain http://localhost on the test computer still works.
 * COOKIE_SECURE=true forces it.
 */
function baseOptions(req: Request): CookieOptions {
  return {
    httpOnly: true,
    sameSite: 'strict',
    path: SESSION_COOKIE_PATH,
    secure: req.secure || process.env.COOKIE_SECURE === 'true',
  };
}

export function setSessionCookie(
  req: Request,
  res: Response,
  value: string,
  remember: boolean,
  expiresAt: Date,
): void {
  res.cookie(SESSION_COOKIE, value, {
    ...baseOptions(req),
    // Without "Mantener sesión iniciada" the cookie ends with the browser.
    ...(remember ? { expires: expiresAt } : {}),
  });
}

export function clearSessionCookie(req: Request, res: Response): void {
  res.clearCookie(SESSION_COOKIE, baseOptions(req));
}
