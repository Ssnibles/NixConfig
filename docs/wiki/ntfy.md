# Self-hosted ntfy

The homeserver runs its own ntfy server at `https://ntfy.ssnibles.xyz`.

Traffic goes Cloudflare tunnel to Caddy to `127.0.0.1:2586`. The Caddy vhost uses
`flush_interval -1` so the web app, websocket and server-sent events work.

## Accounts and access

The server is **deny by default**. Only created users can read or publish.

- Admin user: `Ssnibles`
- Password: stored in the password manager
- Topics: `homeserver` (server alerts), `done` (desktop `done`), `pi` (Pi agent)

Create users, grant topic access and mint tokens with the CLI:

```bash
sudo ntfy user add --role=admin Ssnibles
sudo ntfy access Ssnibles homeserver rw
sudo ntfy access Ssnibles done rw
sudo ntfy access Ssnibles pi rw
sudo ntfy token add --label "homeserver alerts" Ssnibles
sudo ntfy token add --label "desktop done" Ssnibles
sudo ntfy token add --label "pi agent" Ssnibles
```

`ntfy` reads `/etc/ntfy/server.yml`, which NixOS generates from
`nixos/modules/ntfy.nix`. The auth database is
`/var/lib/ntfy-sh/user.db`.

Three tokens are in use:

- Server token: `/var/lib/secrets/ntfy.token`, root only. Used by the CPU
  temperature and unit-failure alerts on `homeserver`.
- Desktop token: stored as `NTFY_DONE_TOKEN` in the sops secrets. Used by the
  `done` helper on `done`.
- Pi token: stored as `NTFY_PI_TOKEN` in the sops secrets. Used by the Pi
  extension on `pi`.

Do not put tokens in the Nix store.

## Clients

Add `https://ntfy.ssnibles.xyz` in the ntfy app, log in as `Ssnibles`, and subscribe
to `homeserver`, `done` and `pi`. The web app is the same URL.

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
- `NTFY_DONE_TOPIC=done` from sops
- `NTFY_DONE_TOKEN` from sops

The script sends with `NTFY_URL` and `--token`. The self-hosted server rejects
anonymous publishes.

## Pi agent

The extension `modules/features/apps/pi-agent/extensions/ntfy.ts` is loaded via
`features.piAgent.extensions` in `hosts/baseline.nix`. The shell exports:

- `NTFY_PI_URL=https://ntfy.ssnibles.xyz`
- `NTFY_PI_TOPIC=pi`
- `NTFY_PI_TOKEN` from sops

It publishes to `pi` on:

- `agent_settled`: the run finished, or was aborted
- `ui_prompt_start`: a questionnaire, confirm, select, editor or permission
  prompt is waiting for you
- `ui_prompt_end`: the prompt was answered

Tool failures are not reported. A failed command or edit is normal working
state, and the agent sends a manual message only when the session is blocked,
needs information, is taking much longer than expected, or has a finding worth
knowing. The `ntfy` skill covers the wording and priorities.

The extension is best effort. Missing token or network failure never breaks the
agent. After changing it, run `/reload` inside Pi or start a new session.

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
