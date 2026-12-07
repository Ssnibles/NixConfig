# Firefox & Sidebery Customisation Guide

This guide explains how Firefox Developer Edition UI customisation works in NixConfig, how CSS stylesheets are linked, and how to inspect elements for styling both Firefox (`userChrome.css`) and WebExtensions like Sidebery (`userContent.css`).

---

## Architecture Overview

| File | Scope | Target Elements |
| :--- | :--- | :--- |
| **`userChrome.css`** | **Firefox Native UI** | Toolbar, URL bar, sidebars, context menus, navbar buttons, window frame. |
| **`userContent.css`** | **Web Content & Extensions** | Extension sidebars (e.g. Sidebery), `about:config`, `about:blank`, `about:newtab`. |
| **`colours.css`** | **Theme System** | Dynamic CSS variables generated from your system colour palette (`--fx-bg`, `--fx-accent`, etc.). |
| **`startpage/`** | **Offline New Tab Extension** | The shared new-tab page (`apps/startpage/`), built into a WebExtension for Firefox. |

> [!NOTE]
> `userChrome.css`, `userContent.css`, `tridactylrc`, and `startpage/` are linked into your Firefox profile directory (`~/.mozilla/firefox/dev-edition-default/`) via `nixos.liveLinks`. The startpage uses `contents = true` to symlink individual files into place while letting Hjem declaratively manage generated `colours.css` files, ensuring that live editing is supported without mutating tracked files in your Git workspace. Changes take effect immediately upon restarting Firefox or refreshing the startpage.
>
> The page itself lives in `modules/features/apps/startpage/` and is shared with Helium, which serves the same files from `~/.config/helium/startpage`. Firefox wraps it in an XPI with its own `manifest.json` and `colours.css` at build time.

---

## Inspecting UI Elements with Browser Toolbox

To discover CSS selectors for Firefox UI components:

1. **Enable Developer Tools for Chrome**:
   - Open `about:config` in Firefox.
   - Set `toolkit.legacyUserProfileCustomizations.stylesheets` = `true`
   - Set `devtools.chrome.enabled` = `true`
   - Set `devtools.debugger.remote-enabled` = `true`
2. **Launch the Browser Toolbox**:
   - Press **`Ctrl` + `Shift` + `Alt` + `I`**.
   - Click **OK** on the remote debugging prompt.
3. **Inspect Elements**:
   - Use the **Element Picker** icon (`Ctrl` + `Shift` + `C`) to click any part of Firefox's user interface to view its HTML structure and CSS rules.

---

## Styling Sidebery (`userContent.css`)

Sidebery runs inside an extension frame (`moz-extension://`). Scope rules inside `userContent.css`:

```css
@-moz-document url-prefix("moz-extension://") {
  /* Sidebery custom styles */
  .Tab {
    border-radius: 6px !important;
  }
}
```

---

## Helium Browser Alternative

In addition to Firefox Developer Edition, NixConfig packages the Chromium-based **Helium Browser** via `modules/features/apps/helium/default.nix`. It deliberately mirrors the Firefox module's behaviour and theming wherever Chromium allows:

- Packaged from `inputs.helium` behind a small launcher. Flags live on a wrapper around the shared build instead of a package override: overriding the package re-runs the deb unpack and copies the whole 1.7 GB browser into a fresh store path whenever a flag changes, while the launcher costs about a megabyte. The launcher also rewrites the `Exec=` lines in `helium.desktop`, because the packaged entry points at the unwrapped binary and would otherwise start the browser without any of the flags.
- Declarative Chrome Enterprise policies written to `/etc/chromium/policies/managed/helium-nixos.json` and `/etc/helium/policies/managed/helium-nixos.json`.
- Wayland ozone acceleration injected by the upstream wrapper (`NIXOS_OZONE_WL`), plus GPU/VA-API feature flags and overlay scrollbars.
- **NVIDIA acceleration**: the `helium-nvidia` wrapper sets `LIBVA_DRIVER_NAME=nvidia` and `NVD_BACKEND=direct`, then launches Helium through ANGLE's GL backend (`--use-gl=angle --use-angle=gl`) with `AcceleratedVideoDecodeLinuxGL` and `VaapiOnNvidiaGPUs`, and without the zero-copy decoder. It only exists on hosts with `features.nvidia.enable`. The normal `helium` launcher, and every AMD host, keeps the Mesa defaults (`VaapiVideoDecoder`, zero-copy); the two paths are separate so external link opens still hand off to the existing browser session.
- **Search**: default engine DuckDuckGo, search suggestions disabled.
- **Privacy/security**: telemetry, studies, Safe Browsing extended reporting, Privacy Sandbox, third-party cookies and background networking disabled; HTTPS-only forced; password manager/autofill off (Bitwarden).
- **Startup**: restore last session, no default-browser prompt.
- **Memory**: `HighEfficiencyModeEnabled` pins Memory Saver on, so idle background tabs are discarded and reloaded when you return to them. That is the largest saving with a restored session. `MediaRouter` is disabled as a feature and as a policy, which drops the Cast button and its network calls.
- **Permissions**: every guard (`DefaultGeolocationSetting`, notifications, clipboard, serial, WebUSB, WebBluetooth, local fonts, window management, file system read/write) is set to **1 (ask)**, so the browser prompts instead of refusing silently. A policy value of 2 blocks the request without any UI, which is how a site's save or download can fail with nothing shown. Grant or refuse per site and the choice sticks in `chrome://settings/content`.
- **Extensions**: `Bitwarden`, `Dark Reader`, `SponsorBlock` and `Vimium` are the CRX downloads themselves, declared as flake inputs and loaded unpacked (see below). Each lives at a fixed path under `~/.config/helium/extensions/`, copied there from the store rather than linked. Both details matter. Chromium derives an unpacked extension's ID from its path, so a path that moves loses the settings stored against it; and Chromium will not serve extension resources that resolve outside the extension directory, so a symlinked tree loads but its content scripts never run. uBlock Origin is not among them: Helium bundles its own build of it.
- **Theming**: a Chromium theme extension is generated from the active palette and loaded with `--load-extension`, so chrome colours (`frame`, `toolbar`, `omnibox`, tab text) are applied literally and bypass Material You. Its manifest is written to `~/.config/helium/extensions/theme/manifest.json` for the same stable-ID reason, so a palette change does not leave a stale extension behind. `OverlayScrollbar` gives thin overlay scrollbars.
- **Custom startpage**: a themed local startpage (shared with Firefox's palette via `--fx-*` variables) is materialised at `~/.config/helium/startpage` and used for the new-tab page (via the ungoogled `--custom-ntp` switch) and home button. The page files live once, in `modules/features/apps/startpage/`, and are symlinked into place for live editing; `colours.css` is generated from `config.theme.cssVariables` by Hjem, plus a `color-scheme` that matches the palette so overlay scrollbars and form controls are not painted for the wrong polarity.
- **Keyboard navigation**: `Vimium` is fetched from the Chrome Web Store at build time, patched so the mappings in `modules/features/apps/helium/vimiumrc` are its defaults, and loaded with `--load-extension`. The mappings mirror `tridactylrc` except that `d`/`u` close and restore tabs, so half-page scrolling moves to `<c-d>`/`<c-u>`. DuckDuckGo is the default search and new tabs are left to the browser, so they still land on the custom startpage. Editing `vimiumrc` takes effect after a rebuild.
- Integrated into `modules/features/desktop-env/default-apps.nix` as a selectable default browser.

> [!NOTE]
> Downloads that work in Firefox can fail in Helium when a site uses the File System Access API (`showSaveFilePicker`, `showDirectoryPicker`). The API is Chromium-only, so Helium takes that path while Firefox falls back to a plain download. Guard values of `2` deny the call with no prompt and the download never starts, which is why the guards are `1` (ask). Safe Browsing is a second Chromium-only trap: it has no local-only mode, so `SafeBrowsingProtectionLevel = 1` still checks downloads, unlike Firefox's `browser.safebrowsing.downloads.remote.enabled = false`.

> [!NOTE]
> Chromium has no `userChrome.css`/`userContent.css` equivalent, so arbitrary CSS on the browser *chrome* is impossible. The palette is applied through a generated theme extension loaded with `--load-extension` (theme-extension colours are applied literally, unlike the `BrowserThemeColor` policy which runs the seed through Material You) and through the custom startpage. Helium reads local (including `file://`) new-tab URLs only through the ungoogled `--custom-ntp` switch, and the `NewTabPageLocation` policy silently ignores them.

---

## Extensions in Helium

Helium is built from ungoogled Chromium, and its extension updater leaves `prodversion` out of the request to `clients2.google.com/service/update2/crx`. The Web Store answers `noupdate` for such a request, so **an extension force installed through the `ExtensionSettings` policy never downloads**, whatever its ID. The module no longer writes that policy. Instead each extension is declared in `flake.nix` as a `file` input pointing at the CRX for its store id, and the module unpacks it, drops `update_url` (an unpacked copy that still points at the store would be disabled as soon as it checks in) and loads it with `--load-extension`, which Chromium treats like a policy install.

That means there is nothing extra to remember: `nix flake update` refreshes the extensions along with every other input, and `flake.lock` is the only place a hash is written down. To move just the extensions, `nix flake update helium-ext-bitwarden helium-ext-darkreader helium-ext-sponsorblock helium-vimium`.

To add one, copy an existing `helium-ext-<slug>` input, change the id inside the URL, and rebuild: the module discovers every input with that prefix, and `features.helium.extensions.packages` defaults to all of them. Nothing else needs editing. Set that option explicitly to leave one out. The `prodversion` in a store URL must be a version the store accepts; a stale one gets a `204` with an empty body, which the unpack step rejects with a message pointing at that field. The three query parameters are all load-bearing: `response=redirect` is what returns the CRX instead of an XML manifest, and `acceptformat=crx2,crx3` is what stops the store answering `204`.

**uBlock Origin** is not declared as an input, because Helium bundles its own build in `resources.pak` and registers it as a component extension, so the profile has it without any CRX. Loading the store or GitHub release as well used to give two instances filtering every request twice, each with its own settings; the bundled one is kept because Helium maintains extra lists for it (`assets/helium/`). The store CRX (`cjpalhdlnbpafiamejdnhcphjbkeiagm`) is delisted anyway and answers `204`. To bring custom filters across from the old copy, export them from its dashboard before rebuilding and restore them into the bundled one.

**Dark Reader** opened `darkreader.org/help` on every launch. Chromium reports an unpacked extension loaded with `--load-extension` as newly installed on every start, and the extension opens that page, which asks for donations, on install. The unpack step removes that one `chrome.tabs.create` call through `extensionPatches`; the extension otherwise runs unchanged.

Removing the call is not enough on its own. Chromium caches an extension's service worker script against its URL and never revalidates it, so the profile kept running the cached copy of the old script and the tab kept opening, however often the file was rebuilt. `unpackCrx` now renames the declared service worker to `<name>.<build>.js`, hashing the whole tree, so a changed script gets a changed URL and a fresh cache key.

The version has to move with it. Chromium re-reads `background.service_worker` only when the manifest version changes, so renaming alone leaves the stored registration pointing at a file that no longer exists: the worker never starts (`DidStartWorkerFail` 18) and whatever talks to the background stops working. The same build number therefore also replaces the last version component, so the URL and the version can never disagree. It is the top 16 bits of the tree hash, the range a version component allows, and unpacked extensions accept it going down as well as up, so no ordering is needed.

The whole tree is hashed because the worker's imports are cached with it, which is also why edits to `vimiumrc` now land after a rebuild. The worker keeps its directory, so relative imports still resolve.

`Vimium`'s unpack appends an `Object.assign(defaultOptions, ...)` call to `lib/settings.js` before the worker is hashed, so the mappings in `vimiumrc` are the extension's defaults.

> [!NOTE]
> Chromium keeps only the last `--load-extension` value, so the theme extension, the store extensions and Vimium share one comma separated flag. An unpacked extension cannot be updated by the browser, so an update arrives on the next rebuild after `nix flake update`. Each tree is copied to its fixed path only when the source store path changes, so the ID, and the extension's stored settings, survive that update. Dropping a slug removes its directory on the next activation (anything in `~/.config/helium/extensions` that still holds a `manifest.json` and is no longer managed is deleted), though the profile can keep a disabled entry behind.

---

## Further reading

### Firefox CSS

- [r/FirefoxCSS](https://www.reddit.com/r/FirefoxCSS/): snippets and troubleshooting.
- [MrOtherGuy/firefox-csshacks](https://github.com/MrOtherGuy/firefox-csshacks): a modular collection of `userChrome.css` and `userContent.css` tweaks.
- [Firefox CSS Store](https://firefoxcss-store.github.io/): theme showcase.
- [Firefox Source Docs (Gecko UI)](https://firefox-source-docs.mozilla.org/): browser structure reference.

### Sidebery

- [Sidebery repository](https://github.com/mbnuoshi/sidebery): source, issues and release notes.
- [Sidebery wiki](https://github.com/mbnuoshi/sidebery/wiki): CSS structure and the `--tabs-*` and `--nav-*` variables.

A quick way to list the classes a Sidebery build actually uses:

```bash
unzip -p ~/.mozilla/firefox/*/extensions/\{3c078156-979c-498b-8990-85f7987dd929\}.xpi styles/sidebar.css \
  | grep -o -E '\.[a-zA-Z0-9_-]+' | sort -u
```

### Style rules

- Scope WebExtension CSS with `@-moz-document url-prefix("moz-extension://")`.
- `userChrome.css` rules usually need `!important`; Firefox's internal stylesheets are specific.
- Use the `var(--fx-*)` variables from `colours.css` rather than literal colours, so the UI follows the active palette.
