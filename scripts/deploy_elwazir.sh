#!/usr/bin/env bash
# Deploys the web app to https://english.elwazir.org (self-hosted Caddy).
# Plain static files, no build. The file list comes from scripts/stage-web.mjs
# (ASSETS) so web and APK ship the same set; the web adds sw.js and keeps the
# service-worker registration in index.html.
set -euo pipefail
cd "$(dirname "$0")/.."

SLUG=english
HOST=ssh.elwazir.org
DEST=/mnt/ZFS/elwazir-apps/www/$SLUG

OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT

ASSETS=$(node --input-type=module -e \
  "import {ASSETS} from './scripts/stage-web.mjs'; console.log(ASSETS.join('\n'))")
while IFS= read -r a; do
  cp -R "$a" "$OUT/"
done <<< "$ASSETS"
cp sw.js "$OUT/"

[ -f "$OUT/index.html" ] || { echo "index.html missing, refusing to deploy" >&2; exit 1; }
find "$OUT" -name '.*' -mindepth 1 -prune -exec rm -rf {} +
# mktemp makes the dir 0700; rsync would carry that to the web root.

# mktemp is 0700 and macOS rsync has no --chmod: make everything world-readable for Caddy.
chmod -R u=rwX,go=rX "$OUT"
# Refuse symlinks: they could point outside the staged tree once on the server.
links=$(find "$OUT" -type l)
[ -z "$links" ] || { echo "symlinks in staged output; refusing to deploy:" >&2; echo "$links" >&2; exit 1; }

ssh "$HOST" "mkdir -p '$DEST'"
rsync -az --safe-links --delete-excluded --delete -e ssh "$OUT"/ "$HOST:$DEST/"
echo "Deployed to https://$SLUG.elwazir.org/"
