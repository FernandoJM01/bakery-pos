# Releasing a new version of the till app (M30)

Tablets update themselves from the server: upload the APK in the back
office and each tablet installs it when nobody is selling.

## Build

1. Raise `version:` in `app/pubspec.yaml`. The number after `+` must go up
   every release (Android refuses an update with the same or a lower one).
2. Build one APK for the tablets, pointing at the business's server:

   ```bash
   cd app
   flutter build apk --release --target lib/main_till.dart \
     --target-platform android-arm64 \
     --dart-define=API_BASE_URL=https://pos-laptop.tailad1bf0.ts.net
   ```

   The file is `app/build/app/outputs/flutter-apk/app-release.apk`.
   Do not use `--split-per-abi`: it changes the version number.

## Publish

Back office → Dispositivos → **Actualizaciones de la Caja** → *Subir nueva
versión*. The list below shows each tablet's version and where it is:
descargando, esperando a que no haya venta, instalando, al día or falló.

## The signing key

Every version must be signed with the same key or the tablets refuse it.
The key is **not** in the repository:

- `~/.bakery-pos/caja-release.jks` — the key.
- `~/.bakery-pos/key.properties` — its passwords; copy it to
  `app/android/key.properties` on the computer that builds.

Keep a backup of both files somewhere safe (a password manager or an
encrypted USB stick). If the key is lost, tablets can only be moved to a
new one by uninstalling the app, which means leaving kiosk mode and
re-enrolling each tablet over USB.

## What the tablet does

- Asks the server every 5 minutes, signed in or not, and whenever the
  screen wakes up, for a newer version.
- Downloads it and checks its SHA-256 against the server's.
- Installs it when no cashier is signed in, or between 1:00 and 5:00.
- As device owner it installs without anyone touching the screen, then
  opens the app again; kiosk mode locks again by itself.
- Only tablets where the app is the device owner update by themselves.
- To update right away, the owner or a branch manager taps the update
  button (top bar, from 1.1.3) and then "Buscar e instalar ahora". It
  installs even while signed in; the app closes and opens again.
