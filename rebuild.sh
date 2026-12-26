#!/usr/bin/env bash
# Rebuild the finished website from source. Works standalone — needs Flutter 3.x
# and Python 3 on the machine, nothing from any other repository.
#
#   1. builds the Flutter demo (app-src) into deploy/site/app
#   2. refreshes deploy/site from the website source (site-src)
#   3. strips source maps
set -euo pipefail
cd "$(dirname "$0")"
# Git Bash on Windows rewrites /app/ into a drive path; disable that.
export MSYS_NO_PATHCONV=1

echo "== 1/3 Flutter demo (DEMO_MODE) =="
(cd app-src && flutter build web --release --no-web-resources-cdn \
  --base-href=/app/ --dart-define=DEMO_MODE=true)

echo "== 2/3 Refresh deploy/site from site-src =="
mkdir -p deploy/site
# website source: everything except the built app bundle
(cd site-src && tar cf - --exclude=app .) | tar xf - -C deploy/site
# built app bundle
rm -rf deploy/site/app
cp -r app-src/build/web deploy/site/app

echo "== 3/3 Strip source maps and the unused intro video =="
find deploy/site -name "*.map" -delete
# The DEMO build never plays the in-app splash (the web page shows the WebP);
# the mp4 stays bundled for non-demo builds only, so strip it here.
rm -f deploy/site/app/assets/assets/video/logo-entre.mp4

echo "DONE — serve with:  cd deploy/site && python -m http.server 8123 --bind 127.0.0.1"
