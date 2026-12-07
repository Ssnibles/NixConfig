# Backups: GitHub and Backblaze B2

The homeserver has two independent backup layers.

## GitHub backup

`backup-homeserver` runs at 03:00 and copies the small, irreplaceable service
state into `data-backups/` in the server repository, then commits and pushes it
to GitHub:

- Memos, Authelia, Cloudflare, AdGuard Home, MicroBin
- Secrets from `/var/lib/secrets`
- Syncthing identity and config
- Home Assistant `.storage` and YAML
- Miniflux, Navidrome, Calibre-Web and Atuin databases
- Minecraft settings and player lists

The Minecraft world is snapshotted locally in `/var/backups/minecraft` with a
seven-day rotation. It is not committed to git.

This layer is for quick file recovery and history. It is not a full system
backup.

## Backblaze B2 Restic backup

A second, encrypted copy lives in Backblaze B2:

| Item | Value |
| :--- | :--- |
| Bucket | `ssnibles-homeserver` |
| Repository | `b2:ssnibles-homeserver:/homeserver` |
| Credentials | `/var/lib/restic/restic.env`, root only |
| Schedule | Nightly at 03:40 |
| Retention | 7 daily, 4 weekly, 6 monthly, then prune |
| Check | Sunday at 05:00, 5% data subset |

The B2 application key and the Restic password are in
`/var/lib/restic/restic.env`. The password is also in the password manager.
Without it the B2 data is unreadable. The key is deliberately kept outside the
GitHub backup so a GitHub compromise cannot reach the offsite copy.

### What is included

The backup takes `/` with `--one-file-system` and excludes:

```
/var/lib/music        # the desktop is the source of truth
/var/lib/containers   # podman images
/home/admin/.cache
/var/cache
/var/log
/var/tmp
/tmp
/run
/proc
/sys
/dev
/nix
/boot
```

The Calibre library, Home Assistant state, databases, `/etc`, `/home/admin` and
the server repository are included. The first snapshot was `3b571e7e`, 2.819
GiB.

### Checking

```bash
sudo journalctl -u restic-backup -f
sudo journalctl -u restic-check -f

sudo bash -c 'set -a; . /var/lib/restic/restic.env; set +a; restic snapshots'
sudo bash -c 'set -a; . /var/lib/restic/restic.env; set +a; restic check --read-data-subset=5%'
```

The timers:

```bash
systemctl list-timers restic-backup.timer restic-check.timer
```

## Restore

Restore the latest snapshot into a temporary directory first:

```bash
sudo bash -c 'set -a; . /var/lib/restic/restic.env; set +a;
  restic restore latest --target /tmp/restore'
```

Then copy only the files you need. To restore a single path:

```bash
sudo bash -c 'set -a; . /var/lib/restic/restic.env; set +a;
  restic restore latest --target /tmp/restore --include /var/lib/calibre-web'
```

Do not restore `/etc` or `/var/lib` over a running system without stopping the
affected services first.

## Failure alerts

`restic-backup` and `restic-check` use the existing `notify-failure@` unit,
which publishes to the self-hosted ntfy server. See
[Self-hosted ntfy](ntfy.md).

## Rotating the B2 key

1. Create a new application key for the bucket in Backblaze.
2. Update `/var/lib/restic/restic.env` with the new key ID and key.
3. Run `restic snapshots` to confirm access.
4. Delete the old key in Backblaze.
