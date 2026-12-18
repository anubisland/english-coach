#!/usr/bin/env bash
# Deploys the web app to https://english.elwazir.org (self-hosted Caddy).
# Plain static files, no build. The file list comes from scripts/stage-web.mjs
# (ASSETS) so web and APK ship the same set; the web adds sw.js and keeps the
# service-worker registration in index.html.
set -euo pipefail
cd "$(dirname "$0")/.."

SLUG=english
HOST=admin@ssh.elwazir.org
DEST=/mnt/ZFS/elwazir-apps/www/$SLUG
SSH_CMD='ssh -o ProxyCommand="cloudflared access ssh --hostname %h"'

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
chmod 755 "$OUT"

eval "$SSH_CMD" "$HOST" "mkdir -p '$DEST'"
rsync -az --delete -e "$SSH_CMD" "$OUT"/ "$HOST:$DEST/"
echo "Deployed to https://$SLUG.elwazir.org/"
