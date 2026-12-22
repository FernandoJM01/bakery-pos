#!/usr/bin/env node
// Signs a Cowbread POS licence with Fernando's private key.
//
//   node tools/license/firmar-licencia.mjs --cliente "Panadería X" --cajas 2 [--celulares 5]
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
const tills = Number(opt('cajas'));
const phonesRaw = opt('celulares');
const phones = phonesRaw === undefined ? null : Number(phonesRaw);
if (!customer || !Number.isInteger(tills) || tills < 0 ||
    (phones !== null && (!Number.isInteger(phones) || phones < 0))) {
  console.error('Uso: --cliente "Nombre" --cajas N [--celulares N]');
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
console.error(`Licencia ${payload.id}: ${customer}, ${tills} caja(s), ` +
  `${phones === null ? 'celulares sin límite' : `${phones} celular(es)`}`);
console.log(`${body}.${signature}`);
