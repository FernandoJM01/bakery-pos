# First-time help (M31)

## What people see

- **Owner, back office:** signs in to **Inicio**:
  - "Pon en marcha tu panadería": eight steps, each ticked by itself from the data. Business details and ticket logo, branch addresses, priced products, costs, staff, an active tablet. Printer and kiosk mode happen on the tablet, so the owner ticks those two by hand.
  - How many people have done their tablet tour.
  - What's new.
- **Back office tours:** the panel tour opens the first time on Inicio, and the Inventario tour the first time there. "Ayuda y recorridos" at the bottom of the sidebar repeats either one.
- **Tablet:** whoever can sell gets the cashier's tour the first time they reach the sale screen: products, ticket, discounts, charging, help. "Ahora no" skips it. The "?" in the top bar shows it again.

## Rules

- Every tour can be skipped, and shows once per person. "Seen" is kept per person on the server (`staff.tutorials`), so it follows them to any browser or tablet.
- The tablet also keeps it locally, so a tour isn't repeated while it's offline.
- People who already used the system see each tour once too.

## API

- `GET /v1/me/tutorials`, `PUT /v1/me/tutorials/{key}`: any signed-in person.
- `GET /v1/setup-status`: `settings.manage`.

## Next

- Practice mode on the tablet (phase 2), as in the mockups.
- More section tours: production for bakers, cash for managers.
