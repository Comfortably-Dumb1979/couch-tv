#!/bin/sh
# Starts the bridge in the Unraid container (docs/UNRAID.md).
set -e
stop() { echo "couch-tv: $1"; sleep 30; exit 1; }   # the pause keeps a restarting container from spinning
cd /app
mkdir -p "$HOME"
[ -f config.json ] || stop "config.json is missing (docs/UNRAID.md, step 2)"
if grep -qE '"(SERVER_ADDRESS|TV_ADDRESS|TV_MAC)"' config.json; then
  stop "config.json still has SERVER_ADDRESS, TV_ADDRESS or TV_MAC in it: put the real ones in"
fi
[ -w . ] || stop "this folder is not writable: run chown -R 99:100 on it (docs/UNRAID.md, step 1)"
if [ ! -f remote/dist/index.html ]; then
  echo "couch-tv: building the phone remote (first start only, a minute or two)"
  (cd remote && npm ci --no-audit --no-fund && npm run build) || stop "the phone remote did not build"
fi
sh examples/unraid/lg.sh device || echo "couch-tv: LG's tools are not ready yet; the bridge starts anyway"
exec /venv/bin/python bridge/server.py
