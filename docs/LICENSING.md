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

## Installing the app (no call to the vendor)

- **Free download:** `https://<server>/descargar` (no sign-in) has the newest version the owner uploaded, a QR to open it on another device and the steps. Dispositivos links to it. The file alone enrolls nothing.
- **Till without kiosk / production phone:** install from /descargar, then type the 8-letter code from Dispositivos.
- **Till with kiosk (QR):** in Dispositivos → new device → Caja, "Con modo kiosco (QR)" (on by default). A new or factory-reset tablet: tap the welcome screen 6 times, scan the QR. Android downloads the app from `/v1/app-update/latest/caja.apk`, checks its signing certificate, makes it the device owner, and hands over the server address and the code; the app enrolls and turns kiosk mode on by itself.
  - The QR may carry the Wi-Fi name and password; they are not saved anywhere.
  - The tablet must reach the server address in the QR from its Wi-Fi, before it has Tailscale (for example the laptop's address on the bakery network).
  - Android 12+ needs `ProvisioningModeActivity` and `PolicyComplianceActivity`; older versions use `KioskAdminReceiver.onProfileProvisioningComplete`.
  - The QR's code is valid 30 minutes, for one tablet, and the till takes a place in the licence.
