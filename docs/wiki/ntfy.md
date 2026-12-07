# Self-hosted ntfy

The homeserver runs its own ntfy server at `https://ntfy.ssnibles.xyz`.

Traffic goes Cloudflare tunnel to Caddy to `127.0.0.1:2586`. The Caddy vhost uses
`flush_interval -1` so the web app, websocket and server-sent events work.

## Accounts and access

The server is **deny by default**. Only created users can read or publish.

- Admin user: `josh`
- Password: stored in the password manager
- Topic used by the server and desktop: `homeserver`

Create users, grant topic access and mint tokens with the CLI:

```bash
sudo ntfy user add --role=admin josh
sudo ntfy access josh homeserver rw
sudo ntfy token add --label "homeserver alerts" josh
sudo ntfy token add --label "desktop done" josh
```

`ntfy` reads `/etc/ntfy/server.yml`, which NixOS generates from
`nixos/modules/ntfy.nix`. The auth database is
`/var/lib/ntfy-sh/user.db`.

Two tokens are in use:

- Server token: `/var/lib/secrets/ntfy.token`, root only. Used by the CPU
  temperature and unit-failure alerts.
- Desktop token: stored as `NTFY_DONE_TOKEN` in the sops secrets. Used by the
  `done` helper.

Do not put tokens in the Nix store.

## Clients

Add `https://ntfy.ssnibles.xyz` in the ntfy app, log in as `josh`, and subscribe
to `homeserver`. The web app is the same URL.

Publish from a shell:

```bash
ntfy publish --token "$TOKEN" https://ntfy.ssnibles.xyz/homeserver "message"
```

With the CLI environment variable:

```bash
NTFY_URL=https://ntfy.ssnibles.xyz ntfy publish --token "$TOKEN" homeserver "message"
```

## Server alerts

`nixos/modules/temperature.nix` and `nixos/modules/maintenance.nix` read:

- `homeserver.ntfyUrl`, default `https://ntfy.ssnibles.xyz`
- `homeserver.ntfyTokenFile`, default `/var/lib/secrets/ntfy.token`

The topic remains `homeserver.ntfyTopic`. The old public `ntfy.sh` topic is no
longer used.

## Desktop `done` helper

The fish `done` function calls `ntfy-done`. The shell exports:

- `NTFY_DONE_URL=https://ntfy.ssnibles.xyz`
- `NTFY_DONE_TOPIC` from sops
- `NTFY_DONE_TOKEN` from sops

The script sends with `NTFY_URL` and `--token`. The self-hosted server rejects
anonymous publishes.

## Backup

`backup-homeserver` copies `/var/lib/ntfy-sh/user.db` into
`data-backups/ntfy/`, so users and tokens survive a rebuild. The GitHub backup
and the B2 Restic snapshot both include it.

## Troubleshooting

```bash
systemctl status ntfy-sh
sudo journalctl -u ntfy-sh -n 50

curl -sS -o /dev/null -w '%{http_code}\n' https://ntfy.ssnibles.xyz/
curl -sS -H "Authorization: Bearer $TOKEN" \
  -d "test" https://ntfy.ssnibles.xyz/homeserver
```

A `200` from the publish command means the server accepted the message. If the
public URL fails but the local service is healthy, check the Cloudflare `ntfy`
CNAME and the tunnel ingress.
