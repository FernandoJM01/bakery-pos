#!/usr/bin/env node
// Signs a Cowbread POS licence with Fernando's private key.
//
//   node tools/license/firmar-licencia.mjs --cliente "Panadería X" --cajas 2 [--celulares 5]
//
// --cajas sin-limite (or --celulares sin-limite) means no limit.
//
// The key is read from ~/.bakery-pos/license-private.pem (or LICENSE_KEY) and
// never goes in the repo. Prints the licence: put it in the server's
// deploy/.env as POS_LICENSE=... and restart the server.
import { createPrivateKey, randomUUID, sign } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';

const args = process.argv.slice(2);
const opt = (name) => {
  const i = args.indexOf(`--${name}`);
  return i >= 0 ? args[i + 1] : undefined;
};
const customer = opt('cliente');
const count = (raw) =>
  raw === undefined || raw === 'sin-limite' ? null : Number(raw);
const ok = (n) => n === null || (Number.isInteger(n) && n >= 0);
const tillsRaw = opt('cajas');
const tills = count(tillsRaw);
const phones = count(opt('celulares'));
if (!customer || tillsRaw === undefined || !ok(tills) || !ok(phones)) {
  console.error('Uso: --cliente "Nombre" --cajas N|sin-limite [--celulares N|sin-limite]');
  process.exit(1);
}
const keyPath = process.env.LICENSE_KEY ??
  join(homedir(), '.bakery-pos', 'license-private.pem');
const key = createPrivateKey(readFileSync(keyPath));
const payload = {
  v: 1,
  id: randomUUID(),
  customer,
  tills,
  productionDevices: phones,
  issuedAt: new Date().toISOString(),
};
const body = Buffer.from(JSON.stringify(payload)).toString('base64url');
const signature = sign(null, Buffer.from(body), key).toString('base64url');
console.error(`Licencia ${payload.id}: ${customer}, ` +
  `${tills === null ? 'cajas sin límite' : `${tills} caja(s)`}, ` +
  `${phones === null ? 'celulares sin límite' : `${phones} celular(es)`}`);
console.log(`${body}.${signature}`);
