#!/usr/bin/env bash
# Builds the browser demo of the till: same app as the tablet, with the
# fake server and made-up data (no real server, no client data).
# Output: build/web-demo/ (static files, any web host can serve them) and
# build/demo-pos.zip (the same, with a Mac launcher and a Dockerfile).
set -euo pipefail
cd "$(dirname "$0")/.."

SQLITE_VERSION="$(awk '/^  sqlite3:/{f=1} f&&/version:/{gsub(/"/,"",$2);print $2;exit}' pubspec.lock)"

flutter build web "--${FLUTTER_MODE:-release}" \
  --target lib/main_till.dart \
  --dart-define=USE_FAKE_API=true \
  --output build/web-demo

curl -fsSL -o build/web-demo/sqlite3.wasm \
  "https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-${SQLITE_VERSION}/sqlite3.wasm"

# Self-contained: CanvasKit and fonts are served with the demo, not from
# Google's CDNs (some hosts, like claude.ai artifacts, block those).
python3 - build/web-demo/flutter_bootstrap.js <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
s = s.replace("_flutter.loader.load({", "_flutter.loader.load({\n  config: {canvasKitBaseUrl: 'canvaskit/', fontFallbackBaseUrl: 'gfonts/'},", 1)
open(p, 'w').write(s)
PY
mkdir -p build/web-demo/gfonts
while read -r font; do
  [ -z "$font" ] && continue
  mkdir -p "build/web-demo/gfonts/$(dirname "$font")"
  curl -fsSL -o "build/web-demo/gfonts/$font" "https://fonts.gstatic.com/s/$font"
done < tool/web_demo_fonts.txt

# The demo bakery's photos (smaller copies of server/catalog/fotos).
mkdir -p build/web-demo/demo-photos
cp tool/web_demo_photos/*.jpg build/web-demo/demo-photos/

# Page title for the shared link.
python3 - build/web-demo/index.html <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
s = s.replace("<title>bakery_pos</title>", "<title>Demo POS panadería</title>\n  <meta name=\"claude:search\" content=\"Demostración de un punto de venta para panadería en el navegador, con los mismos pasos que la tableta: elegir quién atiende, abrir caja, vender pan y ver el ticket. Usa datos inventados.\">")
# No <base>: files load relative to the page, wherever it is served
# (a claude.ai artifact lives under a long path).
s = s.replace('<base href="/">', '')
s = s.replace('content="A new Flutter project."', 'content="Demo del punto de venta para panaderías"')
open(p, 'w').write(s)
PY

# Only CanvasKit is used: drop the other renderers, debug symbols and a
# Windows helper a Bluetooth plugin bundles, so the folder stays small.
rm -rf build/web-demo/canvaskit/skwasm* build/web-demo/canvaskit/wimp* \
  build/web-demo/canvaskit/webparagraph build/web-demo/assets/packages/win_ble
find build/web-demo -name '*.symbols' -delete
rm -f build/web-demo/flutter.js.map build/web-demo/.last_build_id
# The client's price list is an app asset (Light's "Cargar lista de
# precios"); it never goes in a demo that is shown to other people.
rm -rf build/web-demo/assets/assets/catalog

# A folder to hand over: the site in web/, a Mac launcher, a Dockerfile
# for a server and a short guide (build/demo-pos, zipped beside it).
rm -rf build/demo-pos build/demo-pos.zip
mkdir -p build/demo-pos
cp -R build/web-demo build/demo-pos/web
cp tool/web_demo_package/* build/demo-pos/
chmod +x "build/demo-pos/Abrir demo.command"
(cd build && zip -qr demo-pos.zip demo-pos)

echo "Demo ready in build/web-demo and build/demo-pos.zip (sqlite3 ${SQLITE_VERSION})"
