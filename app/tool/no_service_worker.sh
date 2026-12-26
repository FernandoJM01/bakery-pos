#!/bin/sh
# Takes the service worker out of a Flutter web build (the back office).
# It kept old files, and the Flutter icon, in browsers that had opened an
# earlier version. The loader stops registering one, and the file left in
# its place removes any that a browser still has, then reloads the page.
# Usage: tool/no_service_worker.sh <build/web folder>
# Runs inside the build container (as the user that wrote the files).
set -eu
web="$1"
perl -0pi -e 's/\n  serviceWorkerSettings: \{.*?\n  \}\n/\n/s' "$web/flutter_bootstrap.js"
if grep -q '^  serviceWorkerSettings' "$web/flutter_bootstrap.js"; then
  # Not fatal: the page still works, it would only keep a service worker.
  echo "no_service_worker: WARNING, the loader still registers one" >&2
fi
cat > "$web/flutter_service_worker.js" <<'JS'
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    for (const key of await caches.keys()) await caches.delete(key);
    await self.registration.unregister();
    for (const client of await self.clients.matchAll()) client.navigate(client.url);
  })());
});
JS
