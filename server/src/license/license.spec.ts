import { generateKeyPairSync, sign } from 'node:crypto';
import { readLicense } from './license';

const { privateKey, publicKey } = generateKeyPairSync('ed25519');
const pub = publicKey.export({ type: 'spki', format: 'pem' }).toString();

function signed(payload: object, key = privateKey): string {
  const body = Buffer.from(JSON.stringify(payload)).toString('base64url');
  const sig = sign(null, Buffer.from(body), key).toString('base64url');
  return `${body}.${sig}`;
}

const good = {
  v: 1,
  id: 'lic-1',
  customer: 'Panadería',
  tills: 2,
  issuedAt: '2026-12-22T00:00:00Z',
};

describe('readLicense', () => {
  it('reads a licence signed with the matching key', () => {
    const l = readLicense(signed(good), true, pub);
    expect(l).toMatchObject({ valid: true, tills: 2, productionDevices: null });
  });

  it('rejects a licence whose number was changed', () => {
    const [, sig] = signed(good).split('.');
    const body = Buffer.from(JSON.stringify({ ...good, tills: 9 })).toString(
      'base64url',
    );
    const l = readLicense(`${body}.${sig}`, true, pub);
    expect(l).toMatchObject({ valid: false, tills: 1, problem: 'invalid' });
  });

  it('rejects a licence signed with another key', () => {
    const other = generateKeyPairSync('ed25519').privateKey;
    expect(readLicense(signed(good, other), true, pub).valid).toBe(false);
  });

  it('without a licence: one till in production, no limit in development', () => {
    expect(readLicense(undefined, true, pub)).toMatchObject({
      tills: 1,
      problem: 'missing',
    });
    expect(readLicense('', false, pub).tills).toBeNull();
  });

  it('keeps a production-phone limit when the licence has one', () => {
    const l = readLicense(signed({ ...good, productionDevices: 5 }), true, pub);
    expect(l.productionDevices).toBe(5);
  });

  it('reads a licence with no till limit', () => {
    const l = readLicense(signed({ ...good, tills: null }), true, pub);
    expect(l).toMatchObject({ valid: true, tills: null });
  });
});
