#!/bin/sh
# LG's side of the setup, run inside the container (docs/UNRAID.md, step 4):
#   docker exec couch-tv sh examples/unraid/lg.sh key       fetch the TV's Developer Mode key
#   docker exec couch-tv sh examples/unraid/lg.sh install   build the TV app and put it on the TV
#   docker exec couch-tv sh examples/unraid/lg.sh remove    take the app off the TV
#   docker exec couch-tv sh examples/unraid/lg.sh device    tell LG's tools about the TV (start.sh does it)
# The TV and the server's address come from config.json, the passphrase from examples/unraid/.env.
set -e
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
PY=${PY:-/venv/bin/python}
cd "$ROOT"
eval "$("$PY" - <<'PYEND'
import json, shlex, sys
try:
    c = json.load(open("config.json", encoding="utf-8"))
except (OSError, ValueError) as e:
    sys.exit(f"config.json could not be read: {e}")
tv = next((t for t in c.get("tvs", []) if t.get("kind") == "lg"), None)
if not tv or not tv.get("ip"):
    sys.exit('config.json has no TV with "kind": "lg" and an "ip"')
for k, v in (("TV_ID", tv["id"]), ("DEVICE", tv.get("ares_device") or tv["id"]), ("TV_IP", tv["ip"]),
             ("SERVER", c.get("bridge", {}).get("host", ""))):
    print(f"{k}={shlex.quote(str(v))}")
PYEND
)"
[ -n "${TV_IP:-}" ] || exit 1
KEY="lg-key/${DEVICE}_webos"

device() {
  [ -f "$KEY" ] || { echo "No Developer Mode key yet. With the Developer Mode app open on the TV and Key Server on, run: lg.sh key"; return 1; }
  [ -n "${LG_PASSPHRASE:-}" ] || { echo "LG_PASSPHRASE is empty in examples/unraid/.env"; return 1; }
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
  cp "$KEY" "$HOME/.ssh/${DEVICE}_webos" && chmod 600 "$HOME/.ssh/${DEVICE}_webos"
  # always made again, so a new address or passphrase is picked up
  ares-setup-device -r "$DEVICE" > /dev/null 2>&1 || true
  ares-setup-device -a "$DEVICE" -i "username=prisoner" -i "host=$TV_IP" -i "port=9922" \
    -i "privatekey=${DEVICE}_webos" -i "passphrase=$LG_PASSPHRASE" > /dev/null || { echo "LG's tools did not take the TV"; return 1; }
  ares-setup-device -l | grep -q "^$DEVICE " || { echo "LG's tools did not keep the TV"; return 1; }
}

case "${1:-}" in
  key)
    "$PY" - "$TV_IP" "$KEY" <<'PYEND'
import os, sys, urllib.request
ip, path = sys.argv[1:]
try:
    with urllib.request.urlopen(f"http://{ip}:9991/webos_rsa", timeout=10) as r:
        key = r.read(65536)
except OSError as e:
    sys.exit(f"The TV did not give its key ({e}). Open the Developer Mode app, switch Key Server on and keep it open.")
if b"PRIVATE KEY" not in key:
    sys.exit("The TV's answer was not a key.")
os.makedirs(os.path.dirname(path), mode=0o700, exist_ok=True)
fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
with os.fdopen(fd, "wb") as f:
    f.write(key)
PYEND
    device
    echo "The TV's key is saved." ;;
  install)
    device
    case "$SERVER" in ""|*.local|SERVER_ADDRESS) echo "Set bridge.host in config.json to the server's number address"; exit 1 ;; esac
    "$PY" lg/build.py --tv "$TV_ID" --bridge "http://$SERVER:${PORT:-5400}"
    chmod -R go= build/lg   # the app carries the remote's password
    ares-install --device "$DEVICE" build/lg/app.couchtv.home_1.0.0_all.ipk
    ares-launch --device "$DEVICE" app.couchtv.home ;;
  remove)
    device
    ares-install --device "$DEVICE" --remove app.couchtv.home ;;
  device) device ;;
  *) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
