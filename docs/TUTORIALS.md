# First-time help (M31)

## What people see

- **Back office, panel tour:** the first time someone signs in, a tour walks the sections they can see, one step each, with the most important thing in each one. It ends on their profile.
- **Profile menu:** click your name at the bottom of the sidebar to repeat the panel tour or the Inventario tour, or to sign out.
- **Inventario tour:** opens the first time you go to Inventario (filters, tabs, detail).
- **Tablet, cashier's tour:** whoever can sell gets it the first time they reach the sale screen: products, ticket, discounts, charging, help. "Ahora no" skips it; the "?" in the top bar shows it again.

## Rules

- Every tour can be skipped, and shows once per person. "Seen" is kept per person on the server (`staff.tutorials`), so it follows them to any browser or tablet.
- The tablet also keeps it locally, so a tour isn't repeated while it's offline.
- People who already used the system see each tour once too.

## API

`GET /v1/me/tutorials` and `PUT /v1/me/tutorials/{key}`, for any signed-in person.

## Next

- Practice mode on the tablet (phase 2), as in the mockups.
- More section tours: production for bakers, cash for managers.
