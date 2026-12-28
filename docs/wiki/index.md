# NixConfig Feature Wiki & User Guide

Welcome to the **NixConfig Feature Wiki**. This collection of guides provides in-depth documentation, architecture references, and workflow manuals for the subsystems, tools, and environments configured in this repository.

---

## Wiki Articles

### Learning & Reference
- **[Learning Nix, NixOS & the Flake Ecosystem](learning-nix.md)**  
  A staged reading path for the Nix language, the CLI and store, NixOS modules, flakes, packaging and operations: a first read and reference for each stage, exercises against this repository, language traps, and where each concept lives in the tree.

### Core Desktop & Shell Frameworks
- **[Wayland Compositors Guide](compositors.md)**  
  Architecture and configuration for MangoWC (DWM-style tiling, gestures, screenshots), Niri (infinite scrollable tiling), Hyprland (Lua configuration), Shikane multi-monitor display daemon, and Vicinae application launcher.
- **[Quickshell Desktop Shell Bar](quickshell.md)**  
  Modular QML desktop shell architecture: singletons (`Colours.qml`, `Config.qml`, `WmService.qml`, `AudioService.qml`, `BrightnessService.qml`, `NetworkService.qml`, `BatteryService.qml`, `LogitechService.qml`, `BluetoothService.qml`, `TrayService.qml`, `SystemService.qml`, `ClockService.qml`, `NotificationService.qml`, `MediaService.qml`), unified status bar (`bar.qml`), Command Centre dashboard, session lock screen, and notification daemon.
- **[QML Component Testing](qml-testing.md)**  
  Throwaway-shell workflow for changing one Quickshell component without restarting the live shell: a copied config, a minimal `shell.qml`, `qs -p`, screenshots and pixel measurement, `qmllint` with the shell's own import paths, and the traps that make a test instance lie to you.
- **[Terminal Workflow: Kitty, Tmux, Yazi & Pet](terminal-workflow.md)**  
  Terminal stack optimisations: Kitty in single-instance shared GPU memory mode, Tmux multiplexer with Sesh and floating popups, Yazi file manager, Pet fuzzy snippet picker (`Ctrl+P`), Fish shell with cached FZF directory indexing, and synced Atuin history.
- **[Zellij Workspace Multiplexer](zellij.md)**  
  Locked-mode Zellij with a backtick leader: KDL template files, keymap preset, palette theme, tab template and swap layouts, the `zjbar` status bar and `zjcmd` command and session palette, and the plugin permission seeding that keeps rebuilds prompt-free.

### Developer Toolchains & Editors
- **[Development Shells](dev-shells.md)**
  One shell per language in `templates/<name>/shell.nix`, and one flake template per shell in `templates/<name>/flake.nix`: the standard workflow, the per-project `flake.nix`, adding and removing packages, custom commands, overlays and pinning, adding or removing a template, the repository shell, and troubleshooting.
- **[Declarative Neovim & Lua Plugins](neovim.md)**  
  Declarative Neovim built from the nightly overlay and customised via modular Lua files in `modules/features/nvim-src/`. Covers language servers (`qmlls` and `zls` wrappers), Blink.cmp, Conform formatters, Gitsigns, the Oil and neo-tree file views, and floating `jjui` integration.
- **[Godot 4 and Rust](godot.md)**  
  Godot 4 with gdext, cargo-watch and the project `godot` shell, plus editing Rust, GDScript and shaders in Neovim with the Godot external editor pipe and built-in GDScript language server.
- **[Jujutsu (jj) Cheat Sheet](jujutsu.md)**  
  Complete reference for the Git-compatible Jujutsu VCS: Git vs jj mental models, daily workflows, bookmarks, remote push/pull flows, history rewriting, conflict resolution, and shell aliases.

### Artificial Intelligence & Autonomous Agents
- **[AI Development Tools: Pi Coding Agent](ai-tools.md)**  
  Terminal AI workflows: Pi coding agent harness (`pi.nix`) with prompt extensions, plan mode and Bubblewrap sandboxing (`jail.nix`).

### Hardware, Embedded & Engineering
- **[ESP32 & Arduino Development](esp32-arduino.md)**  
  Toolchain and workflow for programming Espressif ESP32 microcontrollers using `arduino-cli`, `esptool`, workflow scripts (`esp-init`, `esp-compile`, `esp-upload`, `esp-monitor`), and automatic Neovim / Clangd LSP compilation database generation (`esp-gen-lsp`).
- **[WRAMP Toolchain & Simulator](wramp.md)**  
  Waikato RISC Architecture MicroProcessor environment inside an isolated Ubuntu 22.04 Distrobox container: `wasm`/`wlink`/`wobj`, the `wcc` C compiler, the `wsim` Mono GUI simulator, `remote`/`down`, `trim`, and WRAMPmon.

### Media, Audio & Applications
- **[Media, Document Viewer & Audio Stack](media-audio.md)**  
  High-performance media tools: MPV video player with Vulkan `gpu-next` pipeline and custom scripts (`modernz`, `thumbfast`), Zathura PDF reader with theme-aware dark mode and SyncTeX Neovim jumping, PipeWire low-latency audio with AutoEq equaliser sinks, the beets music library manager, the Sonora player, and `ytplay`.
- **[Music Library Pipeline: Beets, microSD & Navidrome](music-library.md)**  
  End-to-end path from `beet import` to the HiBy player and the server: FAT-safe filenames, the Opus conversion, the microSD copy, the local server copy, Navidrome settings (`PurgeMissing`, artwork cache), and the faults these rules prevent.
- **[Ebooks: Calibre, Calibre-Web & Kobo Sync](ebooks.md)**  
  Desktop Calibre library on `/data`, one-way Syncthing to `/var/lib/calibre`, Calibre-Web at `books.ssnibles.xyz`, adding books, reconnecting the database, HTTPS Kobo downloads, and shelf or whole-library sync.
- **[Backups: GitHub and Backblaze B2](backups.md)**  
  Two backup layers: the nightly service state pushed to GitHub, and an encrypted Restic snapshot of the server to Backblaze B2, including the exact excludes, retention, checks and restore steps.
- **[Self-hosted ntfy](ntfy.md)**  
  The homeserver's own ntfy at `ntfy.ssnibles.xyz`: Caddy and Cloudflare routing, deny-by-default accounts, server and desktop tokens, moving temperature and failure alerts off ntfy.sh, and the `done` helper.
- **[Firefox & Sidebery Customisation](firefox.md)**  
  Guide for customising Firefox Developer Edition native UI (`userChrome.css`), Sidebery vertical tab bar (`userContent.css`), offline startpage WebExtension, and Helium browser alternative.
- **[Gaming, Steam & DualSense Controllers](gaming.md)**  
  Gaming configuration on NixOS: Steam with Millennium UI skinning, Gamescope sandboxed micro-compositor sessions, MangoHud performance overlay, and PlayStation 5 DualSense controller pairing via `dualsense-pair`.
- **[FL Studio on Wine](flstudio.md)**  
  Running the Windows DAW on NixOS: the `flstudio` wrapper and its prefix, installing from an Image-Line account, WineASIO into PipeWire's JACK server, the 256 sample graph period, MIDI, Windows plugins and sample libraries on the data volume, and the faults behind silence.
- **[Frame Remote Desktop Client](frame.md)**  
  Nutanix Frame Desktop-as-a-Service client inside an isolated Ubuntu 24.04 Distrobox container: repacked `.deb` with a container-safe post-install script, host `frame` launcher, `frame://` SSO URL handling, audio passthrough, and USB device redirection.

### Application Packaging & Sandboxing
- **[Flatpak & Sandboxed Applications](flatpak.md)**  
  Declarative Flatpak management via `nix-flatpak`: the Flathub remote, remote-backed apps such as Sober (Roblox), GitHub-release bundle tracking for Nuvio Desktop and Antra without Nix pins, activation-time installation, update behaviour, overrides, and troubleshooting.

### System & Secrets
- **[Declarative Secrets: sops-nix](secrets.md)**  
  Encrypted values in `secrets/common.yaml`, decrypted at activation into `/run/secrets`: the recipient model, installing the shared age key on a host, the verification checks to run before the first reboot, and the boot error a missing key produces.

### Networking & Synchronisation
- **[Networking, Tailscale, Syncthing & Atuin Synchronisation](networking-sync.md)**  
  Encrypted mesh networking with Tailscale, battery-optimised peer-to-peer folder synchronisation with Syncthing, Atuin shell history sync through the self-hosted server (including first-machine registration and per-machine login), systemd-resolved DNS-over-TLS, and iwd wireless configuration with Opportunistic Wireless Encryption.

---

## Configuration Map

| Subsystem | Primary Nix Module Location | Custom Config / Source | Wiki Guide |
| :--- | :--- | :--- | :--- |
| **Compositors** | `modules/features/desktop-env/` | `mangowc/`, `niri/`, `hyprland/`, `shikane/`, `vicinae/` | [compositors.md](compositors.md) |
| **Quickshell UI** | `modules/features/desktop-env/quickshell/` | `modules/features/desktop-env/quickshell/config/` | [quickshell.md](quickshell.md) |
| **Live Link Registry** | `modules/core/live-links.nix` | Declarative symlink engine with `contents = true` | [neovim.md](neovim.md) / [quickshell.md](quickshell.md) |
| **Terminal & Multiplexers** | `modules/features/apps/kitty.nix`, `modules/features/shell/` | `modules/features/shell/pet/`, `tmux.nix`, `zellij.nix`, `zellij-plugin/` | [terminal-workflow.md](terminal-workflow.md) |
| **Development Shells** | `templates/*/shell.nix`, `modules/core/devshells.nix`, `modules/core/checks.nix`, `modules/core/templates.nix` | `templates/`, `modules/packages/dev-init/`, `modules/packages/boilerplate/` | [dev-shells.md](dev-shells.md) |
| **Declarative Neovim** | `modules/features/apps/neovim.nix` | `modules/features/nvim-src/` | [neovim.md](neovim.md) |
| **Godot 4 and Rust** | `modules/features/apps/godot.nix` | `templates/godot/` | [godot.md](godot.md) |
| **Jujutsu (jj)** | `modules/features/shell/cli.nix` | `~/.config/jj/config.toml` | [jujutsu.md](jujutsu.md) |
| **Pi Agent** | `modules/features/apps/pi-agent.nix` | `pi-agent/skills/`, `pi.nix` | [ai-tools.md](ai-tools.md) |
| **ESP32 & Arduino** | `modules/features/apps/development.nix` | `templates/esp32/` | [esp32-arduino.md](esp32-arduino.md) |
| **WRAMP Toolchain** | `modules/features/apps/wramp.nix` | `assets/setup_wramp.sh` | [wramp.md](wramp.md) |
| **Media, Notes & Audio** | `modules/features/apps/media.nix`, `apps/beets.nix`, `system/pipewire.nix` | `modules/packages/uni-notes/`, `mpv.conf`, `zathurarc`, `~/.config/beets/config.yaml` | [media-audio.md](media-audio.md) |
| **Music Library Pipeline** | `modules/features/apps/beets.nix`, `modules/features/shell/pet/snippet.toml` | `~/.config/beets`, `~/.config/rclone/exfat.conf`, homeserver `nixos/modules/navidrome.nix` | [music-library.md](music-library.md) |
| **Ebooks** | homeserver `nixos/modules/calibre-web.nix`, client `modules/features/system/syncthing.nix` | `~/.config/calibre`, Syncthing `calibre-6t9xk` | [ebooks.md](ebooks.md) |
| **Backups** | homeserver `nixos/modules/backup.nix`, `restic.nix` | `/var/lib/restic/restic.env`, Backblaze B2 | [backups.md](backups.md) |
| **Secrets** | `modules/features/system/sops.nix` | `.sops.yaml`, `secrets/common.yaml`, `/var/lib/sops-nix/key.txt` | [secrets.md](secrets.md) |
| **ntfy** | homeserver `nixos/modules/ntfy.nix`, `web-services.nix`, `cloudflared.nix` | `/var/lib/secrets/ntfy.token`, sops token | [ntfy.md](ntfy.md) |
| **Firefox & Helium** | `modules/features/apps/firefox/`, `apps/helium/` | `userChrome.css`, `userContent.css`, `apps/startpage/`, `vimiumrc` | [firefox.md](firefox.md) |
| **Gaming & Minecraft** | `modules/features/apps/gaming.nix`, `apps/minecraft.nix` | `dualsense-pair/`, Prism Launcher | [gaming.md](gaming.md) |
| **Frame Remote Desktop** | `modules/features/apps/frame.nix` | `assets/setup_frame.sh` | [frame.md](frame.md) |
| **Flatpak & Sandboxed Apps** | `modules/features/system/flatpak/` | `nix-flatpak`, Flathub remote | [flatpak.md](flatpak.md) |
| **Tailscale, Syncthing & Atuin** | `modules/features/system/tailscale.nix`, `syncthing.nix`, `modules/features/shell/atuin.nix` | Tailscale client, Syncthing service, Atuin server at `atuin.ssnibles.xyz` | [networking-sync.md](networking-sync.md) |
