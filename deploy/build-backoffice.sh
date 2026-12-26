#!/bin/sh
# Builds the back office (Flutter web) into deploy/backoffice using Docker,
# so the bakery computer needs no Flutter install.
set -eu
cd "$(dirname "$0")/.."
docker run --rm -v "$PWD/app:/app" -w /app ghcr.io/cirruslabs/flutter:stable \
  sh -c "flutter pub get && flutter build web --release --target lib/main_backoffice.dart"
deploy/no-service-worker.sh app/build/web
# Replace the contents, not the folder: the running web container keeps
# serving the folder it mounted, so a new folder would go unseen until restart.
mkdir -p deploy/backoffice
find deploy/backoffice -mindepth 1 -delete
cp -R app/build/web/. deploy/backoffice/
echo "back office copied to deploy/backoffice"
