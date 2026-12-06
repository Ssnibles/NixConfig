# Ebooks: Calibre, Calibre-Web & Kobo Sync

This guide covers the desktop Calibre library, the one-way Syncthing copy on the
homeserver, Calibre-Web at `books.ssnibles.xyz`, and Kobo sync.

The desktop is the source of truth. Calibre-Web reads the server copy and never
writes back. Books are added on the desktop, synced to the server, and then
served to the Kobo.

## Where things live

| Piece | Location |
| :--- | :--- |
| Desktop Calibre library | `~/data/Media/Calibre Library` on the `/data` drive |
| Desktop Calibre config | `~/.config/calibre/global.py.json` |
| Syncthing folder | `calibre-6t9xk`, send-only on the desktop |
| Server library | `/var/lib/calibre`, receive-only |
| Calibre-Web | `https://books.ssnibles.xyz` with its own account |
| Server module | `nixos/modules/calibre-web.nix` |
| Client Syncthing | `modules/features/system/syncthing.nix` |
| Kobo config | `.kobo/Kobo/Kobo eReader.conf` |

The old import folders `~/data/Media/Books` and
`~/data/Media/Books-from-kobo` were staging only. Every title in them is now in
Calibre, so they can be deleted after a final check with the commands under
[Checking](#checking).

## Adding a book

1. Open Calibre on the desktop. The library must be
   `~/data/Media/Calibre Library`, not the old path under the home directory.
2. Add the book.
   - GUI: **Add books**, or drag files into the Calibre window.
   - CLI:
     ```bash
     calibredb add ~/Downloads/book.epub \
       --with-library "$HOME/data/Media/Calibre Library"

     calibredb add -r ~/Downloads/books \
       --with-library "$HOME/data/Media/Calibre Library"
     ```
     `-r` adds a folder recursively. Add `-m ignore` to skip duplicates.
3. Edit the title, author, series, cover and other metadata in Calibre. This is
   what Calibre-Web and the Kobo will show.
4. Wait for Syncthing to finish. The desktop folder is send-only and the server
   folder is receive-only, so the server copy follows the desktop. Do not edit
   the server copy.
5. Calibre-Web caches the Calibre database, so reconnect it:
   - **Admin → Reconnect Calibre Database**, or
   - **Admin → Scheduled Tasks → Reconnect Calibre Database** with a 10 minute
     interval, so new books appear automatically.
6. Optional: add the book to a shelf, edit the shelf, and enable
   **Sync this shelf with Kobo device**. If you use shelves, also enable
   **Only sync books from selected shelves** on the Calibre-Web user.
7. On the Kobo, tap **Sync** and open the book when it appears. Calibre-Web
   converts it to KEPUB during the download.

## Do not

- Do not add or edit books in `/var/lib/calibre` on the server. The folder is
  receive-only and changes there are not sent back to the desktop.
- Do not enable uploads in Calibre-Web. The next one-way sync would overwrite
  them, so `enableBookUploading` is deliberately `false`.
- Do not keep a second Calibre library. The desktop library at
  `~/data/Media/Calibre Library` is the only source of truth.

## Calibre-Web database

Calibre-Web reads the Calibre `metadata.db` from `/var/lib/calibre`. Syncthing
copies the database and the book files together, but Calibre-Web keeps its own
cached copy in memory until it reconnects.

The reliable sequence is:

1. Add or edit the book in Calibre.
2. Let Syncthing report the folder as up to date.
3. Run **Reconnect Calibre Database**, or wait for the scheduled reconnect.
4. Sync the Kobo.

If a book appears on the desktop but not in Calibre-Web, the database has not
been reconnected yet.

## Kobo sync setup

1. In Calibre-Web, open **Admin → Basic Configuration → Feature Configuration**.
   Enable **Kobo sync**, set **Server External Port** to `443`, and optionally
   enable **Proxy unknown requests to Kobo Store**.
2. Open **Admin → Manage Users → Ssnibles → Kobo Sync Token → Create/View** and
   copy the endpoint.
3. Connect the Kobo over USB and add this to
   `.kobo/Kobo/Kobo eReader.conf`:
   ```
   [OneStoreServices]
   api_endpoint=https://books.ssnibles.xyz/kobo/<token>
   ```
   Replace `<token>` with the token from step 2. Keep `https://`; the server is
   behind a Cloudflare tunnel and Caddy.
4. Eject the Kobo, reboot it, join WiFi, and tap **Sync**.

The Calibre-Web account is `Ssnibles`. The service uses native Calibre-Web
login because Kobo sync and OPDS cannot follow an Authelia redirect.

## Formats and server details

Calibre-Web converts on download. The server has Calibre's `ebook-convert` and
a wrapper named `kepubify-linux-64bit`, because Calibre-Web only accepts that
name on Linux. The Kobo receives KEPUB files without any manual conversion.

Two server details are required for downloads to work:

- The `calibre-web` service runs with `SupplementaryGroups = [ "users" ]`, and
  `/var/lib/calibre` is `admin:users` with group write. The rule is
  `systemd.tmpfiles.rules = [ "Z /var/lib/calibre 0775 admin users -" ];`.
  Metadata embedding writes temporary files into the library directory.
- Kobo download links must be HTTPS. The service builds them with
  `_scheme="https"` in `cps/kobo.py`, and the external port is `443`. Without
  both, the Kobo receives `http://` links and Cloudflare's redirect breaks the
  download.

The Syncthing folder is send-only on the desktop and receive-only on the
server. That is what keeps the server copy read-only for Calibre-Web.

## Checking

Book count on the desktop:

```bash
calibredb list --with-library "$HOME/data/Media/Calibre Library" | wc -l
```

The header adds one line, so 108 books prints 109.

Syncthing status:

```bash
syncthing cli show status
```

The folder should be `idle` with no pending bytes. The server side can be
checked in its Syncthing UI or with the REST API.

Calibre-Web:

```bash
curl -sI https://books.ssnibles.xyz/ | head -1
```

A `302` means Caddy and Cloudflare are reaching Calibre-Web and it is asking for
login.

## Recovery

- If a new book is missing from Calibre-Web, run **Reconnect Calibre
  Database** before changing anything else.
- If the Kobo shows the library but downloads fail, check the Calibre-Web log
  for `Download link format`. It must be
  `https://books.ssnibles.xyz/...`, not `http://`.
- If the Kobo has missed books, reset the server sync state and sync again:
  ```bash
  sudo sqlite3 /var/lib/calibre-web/app.db \
    "delete from kobo_synced_books where user_id=1;"
  sudo systemctl restart calibre-web
  ```
  The next sync resends the whole library. The device keeps its local files.
- If the library permissions are wrong, re-apply the tmpfiles rule and restart
  the service:
  ```bash
  sudo systemd-tmpfiles --create
  sudo systemctl restart calibre-web
  ```
- The nightly backup copies `/var/lib/calibre-web/app.db`. The books themselves
  live on the desktop and in `/var/lib/calibre`.

## Files

- Client Syncthing: `modules/features/system/syncthing.nix`
- Desktop Calibre config: `~/.config/calibre/global.py.json`
- Server module: `nixos/modules/calibre-web.nix`
- Server Caddy vhost: `nixos/modules/web-services.nix`
- Cloudflare tunnel: `nixos/modules/cloudflared.nix`
