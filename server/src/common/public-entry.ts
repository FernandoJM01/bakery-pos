import { ForbiddenException, SetMetadata } from '@nestjs/common';
import { Request } from 'express';

/**
 * The public entry (M31): bakers' phones reach the server from the internet
 * through a second nginx door (Tailscale Funnel), which stamps every request
 * with `X-Pos-Entry: public`. nginx overwrites whatever the phone sent, and
 * the server itself is never published, so the header can be trusted; the
 * private door (Tailscale, LAN) does not send it.
 *
 * Through that door only a production phone may do anything: tills, the back
 * office and any other device are turned away, whatever they sign in with.
 */
export const PUBLIC_ENTRY_HEADER = 'x-pos-entry';

export function isPublicEntry(req: Pick<Request, 'headers'>): boolean {
  const raw = req.headers[PUBLIC_ENTRY_HEADER];
  const v = Array.isArray(raw) ? raw[0] : raw;
  return v?.trim().toLowerCase() === 'public';
}

export const OPEN_ON_PUBLIC_ENTRY_KEY = 'openOnPublicEntry';

/**
 * A route a phone needs before it has a device token (health, enrollment,
 * the app download). Every other route on the public entry needs the token
 * of an active production device.
 */
export const OpenOnPublicEntry = () =>
  SetMetadata(OPEN_ON_PUBLIC_ENTRY_KEY, true);

export function publicEntryForbidden(): ForbiddenException {
  return new ForbiddenException({
    code: 'PUBLIC_ENTRY_PRODUCTION_ONLY',
    message: 'Only production phones may use this address',
  });
}
