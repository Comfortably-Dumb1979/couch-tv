# couch-tv on Unraid, for an LG TV

The container in [`examples/unraid/`](../examples/unraid/) is the home computer that stays on: it runs the phone
remote, opens Couch TV when the TV comes on, renews LG's Developer Mode once a day while the TV is on, and builds
the TV app and puts it on the TV. No other computer is needed.

Written for an LG OLED48B4PUA (B4, 2024, webOS 24). Limits of couch-tv on an LG: [LG.md](LG.md#what-works-and-what-does-not).

## Before you start

- **Fixed addresses.** Reserve one in your router for the server and one for the TV. Keep both on the same network,
  not a guest network or a separate VLAN.
- **Port 5400** free on the server. If it is taken, set another `PORT` in step 2.
- **Compose Manager Plus** from Unraid's Community Applications.
- **An LG developer account** (free), from [LG's developer site](https://webostv.developer.lge.com/).
- **Never open a router port** for couch-tv. Traffic on your home network is not encrypted.

All commands go in Unraid's terminal (the `>_` icon), one block at a time.

## 1. Put the files on the server

```sh
mkdir -p /mnt/user/appdata/couch-tv && cd /mnt/user/appdata/couch-tv
```

```sh
curl -fL https://github.com/Comfortably-Dumb1979/couch-tv/archive/refs/heads/claude/zen-bell-m8ktr1.tar.gz | tar -xz --strip-components=1
```

```sh
chown -R 99:100 /mnt/user/appdata/couch-tv
```

The container runs as Unraid's `nobody` user (99:100), not as root, so the folder has to belong to that user.

## 2. Fill in two files

```sh
cp -n examples/unraid/config.example.json config.json; cp -n examples/unraid/.env.example examples/unraid/.env; chown 99:100 config.json; chmod 600 config.json examples/unraid/.env
```

**`config.json`** (`nano config.json`):

- `SERVER_ADDRESS`: the server's number address, for example `192.0.2.20`
- `TV_ADDRESS`: the TV's number address
- `TV_MAC`: the TV's network (MAC) address, for the connection it uses (wired or Wi-Fi)
- your people, weather town and time zone. Every other setting: [CONFIG.md](CONFIG.md)

**`examples/unraid/.env`** (`nano examples/unraid/.env`):

- `BRIDGE_KEY`: the phone remote's password. This makes a good one:

  ```sh
  openssl rand -hex 12
  ```

- `LG_PASSPHRASE`: from step 3
- `TZ`: your time zone

The container does not start without a `BRIDGE_KEY`. Do not also set `bridge.pairing_key` in `config.json`: it would
win over this one.

## 3. Developer Mode on the TV

1. Install **Developer Mode** from the TV's app store, open it and sign in with the LG developer account.
2. Switch **Dev Mode Status** on. The TV restarts.
3. Open Developer Mode again, switch **Key Server** on and **leave the app open**.
4. Put the passphrase it shows in `LG_PASSPHRASE`. Capitals matter.

## 4. Start it and put Couch TV on the TV

Start the container. The first time takes several minutes:

```sh
docker compose -f examples/unraid/compose.yaml up -d --build
```

The TV asks to accept a remote control: move to **Accept**, then press OK, within two minutes. If you miss it, run
`docker restart couch-tv` and it asks again.

Watch the log until it says `listening on 5400` (Ctrl+C stops watching):

```sh
docker logs -f couch-tv
```

Fetch the TV's key, with the Developer Mode app still open:

```sh
docker exec couch-tv sh examples/unraid/lg.sh key
```

Build the app, install it and open it:

```sh
docker exec couch-tv sh examples/unraid/lg.sh install
```

## 5. Check it

1. Your normal LG remote moves around Couch TV and opens an app.
2. On your phone, on the home Wi-Fi, open `http://<server address>:5400`, type the `BRIDGE_KEY`, then add the page to
   the home screen.
3. Turn the TV off, wait a minute and turn it on: Couch TV opens by itself.
4. The next day, the phone remote shows no Developer Mode warning.

The LG remote's Home button still opens LG's own menu. To get back quickly, use
LG's Quick Access: with Couch TV in front, hold a number button on the remote, and that button opens it from then on.

## Changing and updating

- **After a change to `config.json`:** `docker restart couch-tv`
- **After a change to `.env`:** run the `up -d --build` line from step 4 again. If you changed `BRIDGE_KEY`, `PORT` or
  the server's address, run `lg.sh install` too, because the TV app carries them.
- **To update:** run the download and `chown` lines from step 1 again, delete `remote/dist`, then run the `up` line and
  `lg.sh install`. Your settings, keys and history are not in the download, so they stay.
- **Back up** `config.json`, `examples/unraid/.env`, `bridge/data/` and `lg-key/`. They hold passwords and keys.

## Take it off

```sh
docker exec couch-tv sh examples/unraid/lg.sh remove
```

```sh
docker compose -f examples/unraid/compose.yaml down
```

Then switch Dev Mode Status off in the TV's Developer Mode app if you use it for nothing else.
