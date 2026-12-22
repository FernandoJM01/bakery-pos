# Devices and licence

## Two kinds of device

| | Sales till (`TILL`) | Production phone (`PRODUCTION`) |
|---|---|---|
| What for | Selling, cash, orders, everything a role allows | Production, waste and the oven only |
| Kiosk | Yes (device owner) | No; it runs on a baker's own phone |
| Who adds it | The owner in Dispositivos, within the licence | The owner in Dispositivos, any time |
| Limit | The licence's `tills` | None, unless the licence sets `productionDevices` |

On a production phone the server limits every session to production, even for the owner (the auth guard and the staff bundle use `permissionsOnDevice`), so a modified app can't sell from it either. Sales and shifts from a production device were already refused.

## The licence

- The vendor (Fernando) signs it with an Ed25519 private key kept at `~/.bakery-pos/license-private.pem` on his Mac. **It is never committed. Back it up**: without it no new licence can be signed (a new key means replacing the public key in `server/src/license/license.ts` and re-signing every client's licence).
- The server holds only the public key. A licence whose numbers were changed fails the signature check.
- Without a valid licence, a production server allows **one** till. Development and tests have no limit.
- A pending or active device takes a place; revoking one frees it. Activation checks again, so codes made before a licence was installed still respect it.
- Dispositivos shows the licence ("Cajas: 1 de 2") and explains when it is full. A full licence answers `409 LICENSE_LIMIT`.

### Issue or change a licence

```bash
node tools/license/firmar-licencia.mjs --cliente "Panadería X" --cajas 2
```

`--cajas sin-limite` gives no till limit. Add `--celulares N` to limit production phones. The command prints the licence. On the client's server, put it in `deploy/.env` as `POS_LICENSE=...`, then restart the server (`docker compose up -d server`).
