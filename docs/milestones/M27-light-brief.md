# M27 — Light edition: one tablet, no server

Requested by Fernando, 12 Dec 2026. One client starts this week on a single
Android tablet with no server, for one or two weeks, and knows the limits.

## The decision

One app, two **editions**, chosen once per tablet at first start:

| | Conectado (Enterprise) | Independiente (Light) |
|---|---|---|
| Where data lives | Server; the tablet keeps an offline copy | The tablet |
| Setup | Enroll with the server | Local setup wizard |
| Staff, products, prices | Back office | On the tablet |
| Reports | Back office / server | On the tablet, from its own data |
| Branches, transfers, devices | Yes | No (one tablet) |

The edition is stored on the tablet (`SecureStorageKeys.edition`), not
compiled in: the same APK serves both. Screens never ask "is this Light?";
they ask the edition's **capabilities** (`EditionCapabilities`), so the
packaging can change without touching screens.

The till is already offline-first: sales, shifts, cash counts and stock are
written to the tablet with an outbox record. In Light the API client is a
local client that answers every call as "no connection", so the existing
offline paths (PIN login, sales, cortes) run as they do today, and the
outbox is **kept**: when the client upgrades, the tablet is enrolled and the
outbox uploads, so no sale is lost.

Improvements land in both editions because the screens, ticket, taxes and
permissions are shared; only the data source differs.

## Phase 1 (this PR series)

1. **Edition and setup.** The first screen offers "Conectar a un servidor"
   or "Usar sin servidor". Light setup asks for the business (trade name,
   branch name, address, phone, ticket footer) and the owner (name, PIN
   twice). It creates the owner with an Argon2id PIN verifier (same format
   as the server's), the role permissions (copied from the server's
   `ROLE_PERMISSIONS`), the folio prefix, and the default tax rates
   (IVA 0 %, IVA 16 %, IEPS 8 %).
2. **Datos del negocio** become real settings read by the ticket, for both
   editions (the demo constant stays as the fallback).
3. **Sections.** Light shows Ventas, Caja, Historial and the new local admin
   sections. Producción, Inventario, Pedidos and Horno are off in Light
   (one tablet; the bakers will not register on it) and come last.
4. **Empleados** on the tablet (owner): add, edit name and role, change PIN,
   deactivate. Roles: Dueño, Gerente, Cajero.
5. **Productos** on the tablet (owner): categories, products, one or more
   presentations with price, tax, active/inactive.
6. **Reportes** on the tablet: today / yesterday / 7 days / a date; sold,
   tickets, average, refunds, by product, by cashier, by hour, cortes (Z).
7. **Respaldo**: save a backup file (encrypted with a password the owner
   chooses) and restore it. A reminder when the last backup is older than a
   day.
8. **Bluetooth printer**: pick a paired printer; print test page with
   accents and ñ; code page setting.

## Acceptance

- A fresh install in Light reaches a working sale with a printed ticket
  without any network.
- No request leaves the tablet in Light.
- Staff created on the tablet log in with their PIN; a cashier cannot open
  Empleados, Productos or Reportes of the whole day beyond their shift.
- A backup restored on a clean install shows the same sales and staff.
- Enterprise behaves exactly as before (all existing tests pass).

## Not in Light

Multiple tablets, branches, transfers, a web back office, server audit log.
Later: Pedidos with anticipos offline, Producción/Inventario, and the
upgrade ("Conectar este equipo a un servidor") that uploads products,
staff and the outbox.
