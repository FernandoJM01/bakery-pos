# First-time help (M31)

## What people see

- **Back office, panel tour:** the first time someone signs in, a tour walks the sections they can see, one step each, with the most important thing in each one. It ends on their profile.
- **Profile menu:** click your name at the bottom of the sidebar to repeat the panel tour or the Inventario tour, or to sign out.
- **Inventario tour:** opens the first time you go to Inventario (filters, tabs, detail).
- **Tablet, cashier's tour:** whoever can sell gets it the first time they reach the sale screen: products, ticket, discounts, charging, help. "Ahora no" skips it; the "?" in the top bar shows it again.
- **Tablet, «Novedades» (what's new):** after an update, everyone who has already seen the cashier's tour gets a card with what's new in this release, only what their role and the edition can use (Light: no Pedidos). «Ver dónde están» rings the real buttons one by one (Merma, Pan frío, Caja, Pedidos); «Después» brings the card back at the next sign-in. Someone new gets the cashier's tour instead and the news counts as seen. The "?" is now a menu: Novedades (an orange dot while unseen) and the sale tour.
- **Empleados:** the owner sees, per person, Visto (and when) · Pendiente · No aplica for this release's news, plus "3 de 5 personas ya vieron lo nuevo". In Light, Administrar › Empleados shows what was seen on that tablet.

## Rules

- Every tour can be skipped, and shows once per person. "Seen" is kept per person on the server (`staff.tutorials`), so it follows them to any browser or tablet.
- The tablet also keeps it locally, so a tour isn't repeated while it's offline.
- People who already used the system see each tour once too.

## API

`GET /v1/me/tutorials` and `PUT /v1/me/tutorials/{key}`, for any signed-in person. `GET /v1/tutorials/{key}/staff` (staff.manage): who has seen a tutorial, by staff id.

## A new release with news

1. Write the new items in `tillNewsItems` (app/lib/features/onboarding/presentation/till_news.dart) and their text in `app_es.arb` (`news…`).
2. Give the release a new key in `Tutorials.tillNews` (e.g. `news.caja-1-1-20`) and `Tutorials.tillNewsVersion`, so everyone sees it once more.
3. Add a `TourTargets.of('…')` on any new button a step rings.

## Next

- Practice mode on the tablet (phase 2), as in the mockups.
- More section tours: production for bakers, cash for managers.
