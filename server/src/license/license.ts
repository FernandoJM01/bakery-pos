import { createPublicKey, verify } from 'node:crypto';

/**
 * The licence: how many sales tills (and, optionally, production phones) this
 * server may have. Fernando signs it with his private key (never in this
 * repo, see tools/license); the server only holds the public key, so a
 * changed number breaks the signature.
 *
 * Format: `<base64url(JSON payload)>.<base64url(Ed25519 signature)>`, given
 * to the server in POS_LICENSE.
 */
export const LICENSE_PUBLIC_KEY = `-----BEGIN PUBLIC KEY-----
MCowBQYDK2VwAyEAVQHvTKoS0XL/P4zASqh9a9+lzw8xO8iJ1l8sjOh+N2M=
-----END PUBLIC KEY-----`;

export interface LicensePayload {
  v: 1;
  id: string;
  customer: string;
  /** Sales tills allowed; null means no limit. */
  tills: number | null;
  /** Production phones allowed; null or missing means no limit. */
  productionDevices?: number | null;
  issuedAt: string;
}

export interface License {
  /** Signed and readable. False: the server runs with the fallback below. */
  valid: boolean;
  id: string | null;
  customer: string | null;
  tills: number | null;
  productionDevices: number | null;
  /** Why it isn't valid, for the logs and the back office. */
  problem: 'missing' | 'invalid' | null;
}

/**
 * Without a valid licence a production server allows one till, so a removed
 * or edited licence never unlocks more; development and tests are unlimited.
 */
export function fallbackLicense(
  production: boolean,
  problem: 'missing' | 'invalid',
): License {
  return {
    valid: false,
    id: null,
    customer: null,
    tills: production ? 1 : null,
    productionDevices: null,
    problem,
  };
}

export function readLicense(
  raw: string | undefined,
  production: boolean,
  publicKeyPem: string = LICENSE_PUBLIC_KEY,
): License {
  const text = raw?.trim();
  if (!text) return fallbackLicense(production, 'missing');
  const [body, signature, extra] = text.split('.');
  if (!body || !signature || extra !== undefined) {
    return fallbackLicense(production, 'invalid');
  }
  try {
    const ok = verify(
      null,
      Buffer.from(body, 'utf8'),
      createPublicKey(publicKeyPem),
      Buffer.from(signature, 'base64url'),
    );
    if (!ok) return fallbackLicense(production, 'invalid');
    const payload = JSON.parse(
      Buffer.from(body, 'base64url').toString('utf8'),
    ) as Partial<LicensePayload>;
    const tills = payload.tills ?? null;
    const phones = payload.productionDevices ?? null;
    const count = (n: unknown) =>
      n === null || (Number.isInteger(n) && (n as number) >= 0);
    if (
      payload.v !== 1 ||
      typeof payload.id !== 'string' ||
      typeof payload.customer !== 'string' ||
      !('tills' in payload) ||
      !count(tills) ||
      !count(phones)
    ) {
      return fallbackLicense(production, 'invalid');
    }
    return {
      valid: true,
      id: payload.id,
      customer: payload.customer,
      tills,
      productionDevices: phones,
      problem: null,
    };
  } catch {
    return fallbackLicense(production, 'invalid');
  }
}
