# NixConfig

<div align="center">

[![NixOS 26.05](<https://img.shields.io/badge/NixOS-26.05%20(stateVersion)-5277C3?style=for-the-badge&logo=nixos&logoColor=white>)](https://nixos.org)
[![Nixpkgs Unstable](https://img.shields.io/badge/Nixpkgs-Unstable-5277C3?style=for-the-badge&logo=nixos&logoColor=white)](https://github.com/nixos/nixpkgs)
[![Flake-Parts](https://img.shields.io/badge/Flake--Parts-Modular-blueviolet?style=for-the-badge&logo=nixos&logoColor=white)](https://flake.parts)
[![Dendritic hybrid](https://img.shields.io/badge/Architecture-Dendritic--Hybrid-2ea44f?style=for-the-badge)](https://github.com/mightyiam/dendritic)
[![Hjem](https://img.shields.io/badge/Dotfiles-Hjem-orange?style=for-the-badge)](https://github.com/feel-co/hjem)
[![Limine](https://img.shields.io/badge/Bootloader-Limine-333333?style=for-the-badge&logo=gnu-bash&logoColor=white)](https://limine-bootloader.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)](LICENSE)

A clean, modern, and high-performance **[dendritic-inspired](https://github.com/mightyiam/dendritic)** NixOS configuration designed for daily workstation productivity, embedded systems engineering, AI-assisted development, and low-latency gaming across `desktop` (NVIDIA) and `laptop` (AMD) hardware.

</div>

---

## Screenshots

![screenshot](./screenshots/screenshot_2026-12-07_13-41-04.png)
![screenshot 2](./screenshots/screenshot_2026-12-07_13-41-28.png.png)

## Overview

**NixConfig** uses dendritic discovery with **`flake-parts`** and **`import-tree`**. Every `.nix` file within `modules/` is automatically discovered, then features are composed through one shared module group. Hosts live in their own explicit tree outside the auto-imported modules.

The system follows **`nixos-unstable`** by default for current desktop software, terminal tooling, and development packages. **`nixos-26.05`** stays available through `pkgs.stable` for packages that need a more conservative release.

User environments and dotfiles are managed declaratively using **[hjem](https://github.com/feel-co/hjem)**, a lightweight, module-native alternative to Home Manager that integrates directly into NixOS options.

---

## Table of Contents

- [Overview](#overview)
- [System Architecture](#system-architecture)
- [Key Features](#key-features)
  - [Core System, Boot & Security](#core-system-boot--security)
  - [Networking, Mesh VPN & File Synchronisation](#networking-mesh-vpn--file-synchronisation)
  - [Wayland Desktop & Compositors](#wayland-desktop--compositors)
  - [Quickshell Desktop Shell](#quickshell-desktop-shell)
  - [Terminal, Shell & Multiplexer](#terminal-shell--multiplexer)
  - [Declarative Neovim & Development](#declarative-neovim--development)
  - [Artificial Intelligence & Autonomous Agents](#artificial-intelligence--autonomous-agents)
  - [Version Control with Jujutsu & Git](#version-control-with-jujutsu--git)
  - [Hardware, Microcontrollers & FPGA](#hardware-microcontrollers--fpga)
  - [Media, Documents & Audio Stack](#media-documents--audio-stack)
  - [Browsers & Web Tools](#browsers--web-tools)
  - [Gaming Suite](#gaming-suite)
  - [Flatpak & Sandboxed Applications](#flatpak--sandboxed-applications)
- [Repository Structure](#repository-structure)
- [Hosts Comparison](#hosts-comparison)
- [Wiki & Feature Guides](#wiki--feature-guides)
- [Installation](#installation)
  - [1. Boot NixOS Minimal ISO](#1-boot-nixos-minimal-iso)
  - [2. Automated Bootstrap (`install.sh`)](#2-automated-bootstrap-installsh)
  - [3. Manual Installation](#3-manual-installation)
- [Daily Workflow & Rebuilds](#daily-workflow--rebuilds)
  - [Rebuild Tool (`build.sh`)](#rebuild-tool-buildsh)
  - [Fish Abbreviations & Functions](#fish-abbreviations--functions)
  - [Architecture Diagram Generator (`update_diagram.sh`)](#architecture-diagram-generator-updatediagramsh)
- [Themes & Wallpaper Management](#themes--wallpaper-management)
  - [Colour Palettes](#colour-palettes)
  - [Typography](#typography)
  - [Wallpapers](#wallpapers)
- [Custom Flake Packages](#custom-flake-packages)
- [Flake Templates & Development Shells](#flake-templates--development-shells)
  - [Development Shells](#development-shells)
  - [Generic Dendritic Template (`generic`)](#generic-dendritic-template-generic)
- [Scaffolding with `boilerplate`](#scaffolding-with-boilerplate)
- [Initialising Language Projects with `dev-init`](#initialising-language-projects-with-dev-init)
- [Troubleshooting & Maintenance](#troubleshooting--maintenance)
- [Learning Resources](#learning-resources)

---

## System Architecture

The configuration uses a small, explicit host entry point and a shared module group:

- **`flake.nixosModules.shared`**: every feature module writes here. It holds the feature options, desktop applications, shell setup, and system services.
- **`hosts/default.nix`**: loaded explicitly from `flake.nix`, outside the auto-imported `modules/` tree. It builds one `nixosConfiguration` per host directory.
- **`hosts/baseline.nix`**: the baseline profile. It turns on the features every machine shares, using `lib.mkDefault` so a host can override them.
- **`hosts/shared.nix`**: system settings shared by every host, such as the bootloader, graphics, login manager, and kernel tuning.

Each directory in `hosts/` is one host, and the directory name becomes the flake attribute and the hostname. A host directory holds only the settings that differ from the common baseline. Feature modules default to off. A host turns on the hardware and applications it actually has. Feature options such as `features.nvidia.enable`, `features.gaming.enable`, and `features.minecraft.enable` live in the shared group.

Files starting with an underscore in a host directory (`_hardware-generated.nix`, `_installer-options.nix`) are written by [`install.sh`](install.sh) and picked up automatically. `install.sh` also creates `configuration.nix` for a host that has none, so a machine that has never been seen before installs with the shared defaults.

<!-- DIAGRAM:START -->
```mermaid
flowchart TD
    subgraph Flake["flake.nix (Flake-Parts Entry Point)"]
        Inputs["Inputs: nixpkgs (unstable default), stable, flake-parts, import-tree, hjem, nix-flatpak, neovim-nightly, mangowc, pi-agent..."]
    end

    Tree["inputs.import-tree ./modules<br/>(Filesystem Auto-Discovery)"]
    Flake --> Tree

    subgraph Modules["Auto-imported Modules"]
        Core["modules/core/<br/>helpers, live-links, options, parts, templates, devshells"]
        DevShells["templates/<br/>c, esp32, go, godot, lua, nix, node, python, rust, typst, zig"]
        Features["modules/features/<br/>apps, desktop-env, nvim-src, shell, system"]
        Packages["modules/packages/<br/>boilerplate, dev-init, dualsense-pair, grim, html-server, instrument-serif, jm21-debloat, maple-mono, ntfy-done, plsfail, pokeget, qs-screenshot, sf-pro, tuxedo, uni-notes"]
    end

    Tree --> Core
    Tree --> DevShells
    Tree --> Features
    Tree --> Packages

    subgraph Composition["Composition"]
        Shared["flake.nixosModules.shared<br/>(Base OS, Shell, Audio, Networking, Desktop Apps)"]
    end

    Core --> Composition
    DevShells --> Composition
    Features --> Composition
    Packages --> Composition

    subgraph Hosts["Target Machine Configurations"]
        Host0["nixosConfigurations.desktop<br/>hosts/desktop/"]
        Host1["nixosConfigurations.laptop<br/>hosts/laptop/"]
    end

    Shared --> Host0
    Shared --> Host1

    click Core href "modules/core" "Open core modules"
    click DevShells href "templates" "Open development shells"
    click Features href "modules/features" "Open features modules"
    click Packages href "modules/packages" "Open custom packages"
    click Host0 href "hosts/desktop" "Open the desktop host configuration"
    click Host1 href "hosts/laptop" "Open the laptop host configuration"
```
<!-- DIAGRAM:END -->

Feature modules declare their settings inside `flake.nixosModules.shared`, so features do not import each other directly.

---

## Key Features

### Core System, Boot & Security

- **Limine Bootloader**: Fast, modern EFI bootloader configured with a 5-second timeout and 10-generation history retention.
- **Silent Boot**: Silent kernel boot (`quiet`, `loglevel=3`, `rd.systemd.show_status=false`) with Limine's menu at a 5-second timeout. No Plymouth splash is configured.
- **Display Manager**: Lightweight TTY-based [Ly](https://github.com/fairyglade/ly) login manager with GNOME Keyring PAM integration.
- **Hardware Keyboard Mapping**: Kernel-level Caps Lock swap with Escape configured via udev hwdb (`evdev:atkbd` and `evdev:input`).
- **Kernel & Performance Tuning**: Mainline Linux kernel (`linuxPackages_latest`) with CPU vulnerability mitigations disabled (`mitigations=off`), `nowatchdog`, zstd-compressed initrd, aggressive swappiness (`10`), and VFS cache pressure (`50`).
- **Boot Error Notifier**: Custom daemon ([`journal-error-notify.nix`](modules/features/system/journal-error-notify.nix)) that scans boot logs for critical errors, filters out benign noise, and dispatches a desktop notification upon login.
- **Automated Maintenance**: Fast builds via `nh os switch`, automatic store deduplication (`auto-optimise-store`), and automated garbage collection keeping the latest 3 generations / 30 days.
- **Secrets Management**: `sops-nix` decrypts the encrypted files in `secrets/` at activation and exposes them under `/run/secrets`. The encrypted values are committed; the shared age key lives in a password manager and is installed on each host with `secrets/install-key.sh`. See [`secrets/README.md`](secrets/README.md) for the key setup, and the **[Secrets Guide](docs/wiki/secrets.md)** for the verification steps that must pass before the first reboot.

### Networking, Mesh VPN & File Synchronisation

For in-depth details on mesh routing, battery preservation, and encrypted DNS, refer to the **[Networking, Tailscale, Syncthing & Atuin Synchronisation Guide](docs/wiki/networking-sync.md)**:

- **Tailscale Mesh VPN**: Zero-config WireGuard mesh network client ([`tailscale.nix`](modules/features/system/tailscale.nix)) with trusted `tailscale0` firewall interface, providing private connectivity to the local homeserver and remote hosts.
- **Syncthing Peer-to-Peer File Sync**: Continuous decentralised file synchronisation ([`syncthing.nix`](modules/features/system/syncthing.nix)) syncing `Documents` with the homeserver. Features mobile battery optimisations (disabled relays, NAT traversal, and global discovery) and deferred startup to `graphical.target` to eliminate early boot latency.
- **DNS-over-TLS (DoT)**: Encrypted `systemd-resolved` DNS using Cloudflare (`1.1.1.1`, `1.0.0.1`) with Google DNS fallback (`8.8.8.8`).
- **High-Performance Wi-Fi**: NetworkManager paired with Intel Wireless Daemon (`iwd`) backend supporting Opportunistic Wireless Encryption (OWE / Enhanced Open) and TCP MTU probing.

### Wayland Desktop & Compositors

For compositor keybindings, trackpad gestures, screenshots, and multi-monitor setup, refer to the **[Wayland Compositors Guide](docs/wiki/compositors.md)**:

- **MangoWC (Primary Lightweight Compositor)**: DWM-style tiling compositor with master/stack, dwindle, monocle, and scroller layouts, 3-finger trackpad gestures, tag-based workspaces, TOML config with shared variables, and local development wrapper `mango-dev`.
- **Quickshell Screenshot Overlay**: Frozen-screen capture with drag selection, MangoWC window snapping and a hint bar (`SUPER + s` for the whole screen, `SUPER + Shift + s` to select an area, `SUPER + Ctrl + s` for OCR to the clipboard).
- **Niri (Scrollable Infinite Strip)**: Infinite horizontal strip tiling compositor with Quickshell vertical sidebar integration.
- **Hyprland (Dynamic Workstation Compositor)**: Dynamic tiling compositor configured through [`hyprland.lua`](modules/features/desktop-env/hyprland/hyprland.lua) with theme palette integration.
- **Shikane Dynamic Display Daemon**: Multi-monitor profile daemon ([`shikane/default.nix`](modules/features/desktop-env/shikane/default.nix)) automatically detecting displays and adjusting layouts between laptop-only, dual-screen, and external monitors.
- **Vicinae Application Launcher**: Fast layer-shell launcher daemon ([`vicinae/default.nix`](modules/features/desktop-env/vicinae/default.nix)) running as a systemd user service with theme styling and its native clipboard history picker.

### Quickshell Desktop Shell

For architecture diagrams, singletons, widgets, and IPC commands, refer to the **[Quickshell Desktop Shell Guide](docs/wiki/quickshell.md)**:

- **Modular QML Architecture**: Unified desktop shell framework written in QML, symlinked from `modules/features/desktop-env/quickshell/config/` to `~/.config/quickshell/` via `nixos.liveLinks` (`contents = true`).
- **Multi-Compositor Routing**: Abstract `WmService.qml` routing events and workspace states across MangoWC, Hyprland, and Niri, using `StdioCollector.onStreamFinished` for complete JSON stream decoding.
- **Command Centre Dashboard**: Quick settings dashboard (`SUPER + d`) with quick toggles, sliders, media controls, and hardware telemetry, available as an edge panel or a centred bento widget board.
- **Launcher and Calculator**: Layer-shell launcher on `SUPER + Shift + Space` with desktop-entry search and a small expression evaluator built on the vendored `expr-eval` library (`launcher/Calc.js`).
- **Session Locker with Unified Focus**: Lock screen (`LockScreen.qml`) leveraging `ext-session-lock-v1` and PAM with unified root-scope password focus across multi-monitor setups and modifier key filtering.
- **Notification Daemon & Toast Overlay**: Built-in Freedesktop notification daemon (`NotificationService.qml`) and toast overlay (`NotificationOverlay.qml`).
- **Node.js Unit Testing Suite**: Automated tests (`modules/features/desktop-env/quickshell/tests/*.test.js`) covering `Utils.js` and the launcher calculator in an isolated `vm` environment.

### Terminal, Shell & Multiplexer

For single-instance terminal performance, Tmux session management, Yazi openers, and Pet snippets, refer to the **[Terminal Workflow Guide](docs/wiki/terminal-workflow.md)**:

- **Kitty in Single-Instance Mode**: GPU-accelerated terminal emulator ([`kitty.nix`](modules/features/apps/kitty.nix)) running in shared server mode (`kitty --single-instance`), drastically reducing per-window RAM by sharing GPU texture caches. Features Maple Mono font, capped scrollback, and dynamic theme palette colours.
- **Foot Terminal Alternative**: Lightweight Wayland terminal emulator ([`modules/features/apps/foot.nix`](modules/features/apps/foot.nix)) pre-configured with theme palette integration.
- **Tmux Multiplexer & Sesh**: Advanced terminal multiplexer ([`tmux.nix`](modules/features/shell/tmux.nix)) with backtick prefix, running as a systemd user daemon. Kept in the tree but disabled by default (`features.tmux.enable`); Zellij is the multiplexer the hosts currently run:
  - Sesh session manager (`Prefix + K`) with interactive FZF filtering across sessions, configs, and Git repos.
  - Floating interactive window picker (`Prefix + o`) with live pane preview.
  - Native floating Jujutsu TUI popup (`Prefix + g`).
  - Floating Pet snippet popup (`Prefix + Ctrl-g`) that pastes the chosen command, unexecuted, into the current pane.
  - Floating scratchpad terminal (`Prefix + P` via floax).
  - Resurrect store path sanitiser (`tmux-resurrect-save`) stripping transient Nix store hashes from saved sessions so sessions restore reliably across updates.
  - Alt-passthrough mode (`Prefix + a`) for Neovim line shifting.
- **Zellij Multiplexer & Custom WASI Plugins**: Locked-mode workspace multiplexer ([`zellij.nix`](modules/features/shell/zellij.nix)) with a backtick leader and KDL template files in [`zellij/`](modules/features/shell/zellij), paired with custom Rust WASI plugins in [`zellij-plugin/`](modules/features/shell/zellij-plugin):
  - `zjbar`: single-row status bar showing the leader, the session name, the tab list with each tab's program (`1 · nvim`) and the focused pane's live working directory, with `~` collapsing and grapheme-aware truncation.
  - `zjcmd`: floating command palette (`leader :`) with fuzzy filtering and argument prompts. Session switching and resurrection use Zellij's built-in session manager (`leader S` or `leader w`).
  - Built-in session resurrection saves every 5 seconds and restores the last 1000 lines of each pane. Plugin symlinks in `~/.local/share/zellij/plugins/` keep saved layouts pointing at the current build.
  - Plugin permissions for `zjbar` and `zjcmd` are merged into `~/.cache/zellij/permissions.kdl` on activation, granting every permission to current and old session paths, so neither rebuilds nor resurrected sessions prompt.
- **Yazi File Manager**: Async terminal file manager themed from the active palette ([`yazi.nix`](modules/features/apps/yazi.nix)), with custom image and text openers, hidden entries off by default (`Space` selects, `R` renames in Neovim), and Neovim directory opening.
- **Pet Snippet Manager**: Interactive snippet fuzzy search bound to `Ctrl + P` in Fish (`pet-select`), with parameter forms and a preview pane. Also available in a floating tmux popup via `Prefix + Ctrl-g`, which pastes the chosen command unexecuted into the invoking pane (works over SSH). The library is a TOML file (`modules/features/shell/pet/snippet.toml`) that the generated pet config reads from the checkout, so new snippets need no rebuild, covering NixOS, Git/GitHub, Jujutsu, Tmux, files, system, MangoWC, and on-demand tools.
- **Fish Shell 4+ & Flat FZF**: Fast Fish shell with a borderless, palette-themed FZF (single separator, match counter on the right, path-aware ranking) and Starship prompt.
- **Atuin History Sync**: Shell history synced to the self-hosted server at `atuin.ssnibles.xyz` ([`atuin.nix`](modules/features/shell/atuin.nix)), with Up bound to the synced history search.
- **Long Command Notifications**: `; done` after a long command sends a notification through the self-hosted ntfy server with the exit status and duration, e.g. `nix build; done`. An optional label names the job: `nh os switch; done 'nixos rebuild'`. The topic and token are stored in `secrets/common.yaml` and exposed as `NTFY_DONE_TOPIC` and `NTFY_DONE_TOKEN` in interactive fish shells.
- **Modern Coreutils**: Interactive aliases map the familiar names onto Rust rewrites: `ls`/`tree` to eza, `cat` to bat, `grep` to ripgrep, `find` to fd, `du` to dust, `df` to duf, `ps` to procs, `diff` to difftastic, `xxd` to hexyl, `man` to tldr (with a real man page fallback), and `ping` to gping. `sd`, `ouch`, and `viddy` are installed under their own names. Scripts are untouched because the aliases only exist in interactive shells.
- **Store & Generation Inspection**: `nvd diff` compares two NixOS generations, `nix-tree` browses a closure interactively, and `nix-du` reports store usage by dependency. They are installed with the rest of the CLI tools in [`cli.nix`](modules/features/shell/cli.nix).
- **Starship Prompt**: Transient prompt (`>>`) with indicators for Git status, Nix shell, Node.js, Rust, Python, battery levels, and command execution duration.

### Declarative Neovim & Development

For language server wrappers, completion, DAP, and `:GenerateCompileFlags`, refer to the **[Declarative Neovim Guide](docs/wiki/neovim.md)**:

- **Declarative Neovim Architecture**: Neovim built from the nightly overlay with `pkgs.wrapNeovimUnstable`, and a modular Lua source tree under [`modules/features/nvim-src/`](modules/features/nvim-src/) linked in via `nixos.liveLinks`. Nix owns the package, plugins and toolchain; Lua owns every setting, keymap and LSP config. No runtime plugin manager.
- **Specialised LSP Wrappers**:
  - `qmlls`: Wrapped with QtQuick 6 and Quickshell include flags for real-time QML type checking.
  - `zls`: Wrapped with Wayland, wlroots, libxkbcommon, and libinput system headers for Wayland compositor development.
  - `vtsls`: Configured for TypeScript/JavaScript tooling.
- **C/C++ Tooling & `:GenerateCompileFlags`**: Custom command generating project-local `compile_flags.txt` from active Nix shell flags (`CPATH`, `pkg-config`) for Clangd autocomplete.
- **Language Toolchains**: Language toolchains and project extras live in the standalone shells under [`templates/`](templates/), so each project pins its own compiler, language server and test runner. A small cross-project set is installed globally from [`development.nix`](modules/features/apps/development.nix): Python 3, uv, Typst, the Nix formatters and version control tools.
- **Neovim Plugins**: Blink.cmp completion, Treesitter, FZF-Lua, Oil with clipboard image pasting (`OilPasteImage` / `<leader>p`), a neo-tree sidebar (`<leader>E`), Gitsigns with diagnostic collision prevention, Grug-far find/replace, Flash jump motions, Rustaceanvim, Tiny Inline Diagnostics, LSP reference highlighting and breadcrumbs, sessions and project-root detection, Neotest with Python/Go/Rust/Java/Lua adapters, Neogen annotations, Yanky history, Kulala REST files, and a built-in statusline replacing zline.
- **SyncTeX Inverse Search**: Bidirectional sync between Zathura PDF reader and Neovim source lines powered by `neovim-remote` (`nvr`).
- **Floating Jujutsu TUI (`<leader>gg`)**: Direct invocation of `jjui` inside a centred Neovim floating modal.

### Artificial Intelligence & Autonomous Agents

For extension toggles, sandboxing and plan mode, refer to the **[AI Development Tools Guide](docs/wiki/ai-tools.md)**:

- **Pi Terminal Coding Agent**: Modern coding agent harness ([`pi-agent.nix`](modules/features/apps/pi-agent.nix)) packaged via `pi.nix`. Features built-in safety extensions (turn-by-turn Git stash checkpoints, protected paths blocking writes to `.env` or `.git`, questionnaire select prompts, plan mode) and optional Bubblewrap sandboxing (`jail.nix`).
- **Antigravity CLI & OpenCode**: Terminal AI assistants for interactive code refactoring and autonomous programming.

### Version Control with Jujutsu & Git

For mental model comparisons, daily workflows, bookmarks, and rebase commands, refer to the **[Jujutsu (jj) Cheat Sheet](docs/wiki/jujutsu.md)**:

- **Jujutsu (jj)**: Git-compatible VCS managing changes directly on top of the `.git/` repository.
- **Working Copy as Commit (`@`)**: Automatic snapshotting on every file save without manual staging.
- **jjui TUI Integration**: Fast terminal UI accessible via `Prefix + g` in Tmux or `<leader>gg` in Neovim.
- **Configured Shell Aliases**: Streamlined shortcuts (`j`, `jl`, `jd`, `js`, `jc`, `jn`, `je`, `jb`, `jp`, `jf`, `jup`, `jpull`).

### Hardware, Microcontrollers & FPGA

For flashing workflows, compilation databases, and the WRAMP toolchain, refer to the **[ESP32 & Arduino Guide](docs/wiki/esp32-arduino.md)** and **[WRAMP Toolchain Guide](docs/wiki/wramp.md)**:

- **ESP32 & Arduino Toolchain**: Embedded developer workflow with `arduino-cli`, `esptool`, automated Neovim / Clangd compilation database generation (`esp-gen-lsp`), and helper scripts (`esp-init`, `esp-compile`, `esp-upload`, `esp-monitor`).
- **WRAMP Toolchain & Simulator**: Containerised [WRAMP](https://wramp.wand.nz/) environment running inside an isolated Ubuntu 22.04 Distrobox container — `wasm`/`wlink`/`wobj`, the `wcc` C compiler, the `wsim` Mono GUI simulator, `remote`/`down`, `trim`, and WRAMPmon (`monitor.mem`) with Wayland/X11 GUI passthrough and host launcher wrappers.
- **Hardware Permissions & Udev Rules**: OpenOCD, DFU utilities (`dfu-util`), and udev rules for CP210x, CH340, FTDI FT2232, and Meshtastic hardware with non-root user access.

### Media, Documents & Audio Stack

For hardware acceleration parameters, Modernz theming, SyncTeX setup, and audio routing, refer to the **[Media, Document Viewer & Audio Stack Guide](docs/wiki/media-audio.md)**:

- **MPV Video Player**: Hardware-accelerated video player ([`media.nix`](modules/features/apps/media.nix)) using Vulkan `gpu-next` pipeline, zero-copy decode (`vd-lavc-dr=yes`), VP9 YouTube streaming preferences, Vim-style seeking (`h/j/k/l`), and bundled scripts (themed Modernz OSC, idle-reaped Thumbfast thumbnailer, Quality Menu, Smartskip, MPRIS).
- **Zathura PDF Reader**: Keyboard-driven document viewer with automatic dark mode recolouring matching system theme colours and SyncTeX reverse jumping (`Ctrl + Click` opens Neovim at source line).
- **Sioyek PDF Reader**: Research-oriented document viewer ([`sioyek.nix`](modules/features/apps/sioyek.nix)) running natively on Wayland, with the Zathura settings, palette, and key bindings ported over.
- **PipeWire Low-Latency Audio**: Pro-audio ready PipeWire sound server ([`pipewire.nix`](modules/features/system/pipewire.nix)) with WirePlumber, ALSA, PulseAudio, and JACK support, plus AutoEq equaliser sinks that follow the Aria 2 and HD 450BT automatically (`pipewire-eq on|off|status`).
- **FL Studio on Wine**: Windows DAW ([`flstudio.nix`](modules/features/apps/flstudio.nix)) running in a pinned `wine-staging` prefix with WineASIO into PipeWire's JACK server, a 256 sample graph period for playable latency, and an `flstudio` wrapper that owns the prefix, the ASIO registration and the winetricks verbs. See the **[FL Studio Guide](docs/wiki/flstudio.md)** for the install steps, audio and MIDI setup, and troubleshooting.
- **YouTube Playback CLI (`ytplay`)**: Dedicated CLI utility for playing YouTube videos or music directly into MPV.
- **Music Library (`beets`)**: Tags imports from MusicBrainz and files them into `Artist/Album/Track Title`, with automatic cover art, lyrics, genre, and ReplayGain tagging ([`beets.nix`](modules/features/apps/beets.nix)). FAT-safe filenames keep the library copyable to the microSD card in the HiBy player and to the Navidrome server with identical names. See the **[Music Library Pipeline Guide](docs/wiki/music-library.md)** for the naming rules, the card workflow, and the Navidrome settings.
- **Sonora Music Client**: Native Rust streaming and local-file player ([`sonora.nix`](modules/features/apps/sonora.nix)) built from the upstream flake and substituted from `sonora.cachix.org`, so the Rust tree is downloaded rather than compiled.
- **Nuvio Desktop**: Stremio-addon media player (`com.nuvio.media.desktop`) delivered as a sandboxed Flatpak bundle tracked from GitHub releases — see the [Flatpak Guide](docs/wiki/flatpak.md).
- **Image Viewing**: `imv` image viewer and the **Antra** music library builder Flatpak.

### Browsers & Web Tools

For stylesheet architecture, Sidebery selectors, and browser policies, refer to the **[Firefox & Sidebery Customisation Guide](docs/wiki/firefox.md)**:

- **Firefox Developer Edition**: Browser configuration with FastFox optimisations, declarative `nixos.liveLinks` (`contents = true`) linking `userChrome.css`, `userContent.css`, and `startpage/` without git tree mutation, Sidebery vertical tab bar integration, and an embedded offline startpage WebExtension with Hjem-managed `colours.css`.
- **Helium Browser**: Chromium-based Helium browser alternative ([`helium/default.nix`](modules/features/apps/helium/default.nix)) mirroring the Firefox theming and behaviour via enterprise policies, Web Store extensions declared as flake inputs and loaded unpacked, a themed startpage, and Wayland ozone acceleration. A small launcher wraps the shared browser build, so flag changes no longer copy the whole 1.7 GB package. NVIDIA hosts also get a separate `helium-nvidia` launcher for the ANGLE GL/VA-API path, while the default launcher and AMD hosts keep the Mesa defaults.
- **Centralised Default Applications**: Single source of truth ([`default-apps.nix`](modules/features/desktop-env/default-apps.nix)) managing systemwide MIME associations and default application preferences.

### Gaming Suite

For Steam skinning, Gamescope launch parameters, and controller pairing, refer to the **[Gaming & DualSense Guide](docs/wiki/gaming.md)**:

- **Steam & Millennium**: Steam client wrapped by nixpkgs' `steamWithMillennium` for custom modern CSS themes and community plugins.
- **Gamescope Micro-Compositor**: Isolated sandboxed gaming sessions supporting resolution scaling, AMD FSR upscaling, and refresh rate limiting.
- **GameMode & MangoHud**: Automatic CPU performance governor tuning via GameMode daemon and real-time on-screen telemetry overlay via MangoHud.
- **PlayStation 5 DualSense Controllers**: Full kernel driver support via `hid-playstation` and a custom Bluetooth pairing CLI utility ([`dualsense-pair`](modules/packages/dualsense-pair/dualsense-pair.sh)).
- **Sober (Roblox)**: Community-built Roblox client (`org.vinegarhq.Sober`) installed from Flathub as a sandboxed app — see the [Flatpak Guide](docs/wiki/flatpak.md).
- **Minecraft Java**: Java Edition via PrismLauncher (multi-instance, modded, per-instance Java) with a Temurin 21 JDK ([`minecraft.nix`](modules/features/apps/minecraft.nix)).

### Flatpak & Sandboxed Applications

For declarative app management, GitHub-release bundle tracking, and update behaviour, refer to the **[Flatpak & Sandboxed Applications Guide](docs/wiki/flatpak.md)**:

- **Declarative Flatpak Management**: The Flathub remote and application set are declared in [`flatpak/default.nix`](modules/features/system/flatpak/default.nix) through the [nix-flatpak](https://github.com/gmodena/nix-flatpak) module (NixOS core only provides `services.flatpak.enable`). A `flatpak-managed-install` oneshot handles remote-backed apps, while a `flatpak-bundles` oneshot tracks GitHub-release bundles without Nix pins.
- **Sober (Roblox)**: Roblox client for Linux (`org.vinegarhq.Sober`) from Flathub, refreshed daily so it tracks the live Roblox version.
- **Nuvio Desktop**: Stremio-addon media player (`com.nuvio.media.desktop`) — not published on Flathub, so it is installed from the latest GitHub release `.flatpak` bundle and verified against the release checksums.
- **Antra**: Music library builder (`io.github.anandprtp.Antra`) — not published on Flathub, so it is installed from the latest GitHub release `.flatpak` bundle. Upstream publishes no checksum file, so this bundle is the one entry that skips verification.

### Remote Desktop & Cloud Workstations

For the containerised Frame client setup, refer to the **[Frame Remote Desktop Guide](docs/wiki/frame.md)**:

- **Frame Remote Desktop Client**: Nutanix Frame Desktop-as-a-Service client running inside an isolated Ubuntu 24.04 Distrobox container — repacked `.deb` with a container-safe post-install script, host `frame` launcher, `frame://` SSO URL handling, audio passthrough, and USB device redirection.

---

## Repository Structure

Generated by `assets/update_diagram.sh`; run it after adding or removing files.

<!-- TREE:START -->
```
├── README.md
├── assets/
│   ├── frame.svg
│   ├── setup_frame.sh
│   ├── setup_wramp.sh
│   ├── update_diagram.sh
│   └── wallpapers/
│       ├── SOURCES.md
│       ├── blackbird.jpg
│       ├── catppuccin-latte-observatory.jpg
│       ├── default-dark-highway.jpg
│       ├── default-light-garden.jpg
│       ├── dracula-mountains.jpg
│       ├── everforest-leaves.jpg
│       ├── girl-standing-at-sea.jpg
│       ├── gruvbox-forest.jpg
│       ├── gruvbox-room.jpg
│       ├── gruvbox-staircase.jpg
│       ├── lighthouse.jpg
│       ├── nord-waterfront.jpg
│       ├── rose-pine-dawn-flowers.jpg
│       ├── rose-pine-moon.jpg
│       ├── rose-pine-river.jpg
│       ├── sheppard.jpg
│       ├── solarized-light-meadow.jpg
│       ├── spiral-dark.png
│       ├── stardew-valley-night.png
│       └── tokyo-night-street.jpg
├── build.sh
├── docs/
│   └── wiki/
│       ├── ai-tools.md
│       ├── backups.md
│       ├── compositors.md
│       ├── dev-shells.md
│       ├── ebooks.md
│       ├── esp32-arduino.md
│       ├── firefox.md
│       ├── flatpak.md
│       ├── flstudio.md
│       ├── frame.md
│       ├── gaming.md
│       ├── godot.md
│       ├── index.md
│       ├── jujutsu.md
│       ├── learning-nix.md
│       ├── media-audio.md
│       ├── music-library.md
│       ├── neovim.md
│       ├── networking-sync.md
│       ├── ntfy.md
│       ├── qml-testing.md
│       ├── quickshell.md
│       ├── secrets.md
│       ├── terminal-workflow.md
│       ├── wramp.md
│       └── zellij.md
├── flake.lock
├── flake.nix
├── hosts/
│   ├── baseline.nix
│   ├── default.nix
│   ├── desktop/
│   │   ├── _hardware-generated.nix
│   │   ├── _installer-options.nix
│   │   └── configuration.nix
│   ├── laptop/
│   │   ├── _hardware-generated.nix
│   │   ├── _installer-options.nix
│   │   └── configuration.nix
│   └── shared.nix
├── install.sh
├── modules/
│   ├── core/
│   │   ├── _colour.nix
│   │   ├── _template-dirs.nix
│   │   ├── _template.nix
│   │   ├── checks.nix
│   │   ├── devshells.nix
│   │   ├── formatting.nix
│   │   ├── helpers.nix
│   │   ├── live-links.nix
│   │   ├── options.nix
│   │   ├── parts.nix
│   │   └── templates.nix
│   ├── features/
│   │   ├── apps/
│   │   │   ├── _skills.nix
│   │   │   ├── beets/
│   │   │   ├── beets.nix
│   │   │   ├── communications.nix
│   │   │   ├── content-creation.nix
│   │   │   ├── dbeaver.nix
│   │   │   ├── development.nix
│   │   │   ├── firefox/
│   │   │   ├── flstudio.nix
│   │   │   ├── foot/
│   │   │   ├── foot.nix
│   │   │   ├── frame.nix
│   │   │   ├── gaming.nix
│   │   │   ├── godot.nix
│   │   │   ├── helium/
│   │   │   ├── kitty/
│   │   │   ├── kitty.nix
│   │   │   ├── media/
│   │   │   ├── media.nix
│   │   │   ├── minecraft.nix
│   │   │   ├── neovim/
│   │   │   ├── neovim.nix
│   │   │   ├── pi-agent/
│   │   │   ├── pi-agent.nix
│   │   │   ├── sioyek/
│   │   │   ├── sioyek.nix
│   │   │   ├── sonora.nix
│   │   │   ├── startpage/
│   │   │   ├── three-d-printing.nix
│   │   │   ├── wramp.nix
│   │   │   ├── yazi/
│   │   │   └── yazi.nix
│   │   ├── desktop-env/
│   │   │   ├── _default-apps.nix
│   │   │   ├── _text-mime-types.nix
│   │   │   ├── cursors.nix
│   │   │   ├── default-apps.nix
│   │   │   ├── fonts.nix
│   │   │   ├── hyprland/
│   │   │   ├── mangowc/
│   │   │   ├── niri/
│   │   │   ├── quickshell/
│   │   │   ├── shikane/
│   │   │   └── vicinae/
│   │   ├── nvim-src/
│   │   │   ├── init.lua
│   │   │   ├── lsp/
│   │   │   ├── lua/
│   │   │   └── snippets/
│   │   ├── shell/
│   │   │   ├── _aliases.nix
│   │   │   ├── _fish.nix
│   │   │   ├── _starship.nix
│   │   │   ├── atuin/
│   │   │   ├── atuin.nix
│   │   │   ├── cli/
│   │   │   ├── cli.nix
│   │   │   ├── pet/
│   │   │   ├── shell.nix
│   │   │   ├── tmux/
│   │   │   ├── tmux.nix
│   │   │   ├── zellij/
│   │   │   ├── zellij-plugin/
│   │   │   └── zellij.nix
│   │   └── system/
│   │       ├── base.nix
│   │       ├── bluetooth.nix
│   │       ├── dbus.nix
│   │       ├── flatpak/
│   │       ├── journal-error-notify.nix
│   │       ├── nvidia.nix
│   │       ├── openlogi.nix
│   │       ├── openssh.nix
│   │       ├── pipewire/
│   │       ├── pipewire.nix
│   │       ├── podman-vm.nix
│   │       ├── sops.nix
│   │       ├── startup.nix
│   │       ├── syncthing.nix
│   │       ├── tailscale.nix
│   │       ├── user.nix
│   │       └── wallpapers.nix
│   ├── packages/
│   │   ├── boilerplate/
│   │   │   ├── boilerplate.py
│   │   │   └── default.nix
│   │   ├── dev-init/
│   │   │   ├── default.nix
│   │   │   └── dev-init.py
│   │   ├── dualsense-pair/
│   │   │   ├── default.nix
│   │   │   └── dualsense-pair.sh
│   │   ├── grim/
│   │   │   ├── default.nix
│   │   │   └── stride.patch
│   │   ├── html-server/
│   │   │   ├── default.nix
│   │   │   ├── go.mod
│   │   │   └── main.go
│   │   ├── instrument-serif/
│   │   │   └── default.nix
│   │   ├── jm21-debloat/
│   │   │   ├── default.nix
│   │   │   └── jm21-debloat.sh
│   │   ├── maple-mono/
│   │   │   ├── build-font.sh
│   │   │   ├── config.json
│   │   │   ├── default.nix
│   │   │   └── fonts/
│   │   ├── ntfy-done/
│   │   │   ├── default.nix
│   │   │   └── ntfy-done.sh
│   │   ├── plsfail/
│   │   │   ├── default.nix
│   │   │   └── plsfail.py
│   │   ├── pokeget/
│   │   │   └── default.nix
│   │   ├── qs-screenshot/
│   │   │   ├── default.nix
│   │   │   └── qs-screenshot.sh
│   │   ├── sf-pro/
│   │   │   └── default.nix
│   │   ├── tuxedo/
│   │   │   └── default.nix
│   │   └── uni-notes/
│   │       ├── default.nix
│   │       └── theme.typ
│   └── themes/
│       ├── _palette.nix
│       ├── _roles.nix
│       ├── default.nix
│       └── palette.nix
├── screenshots/
│   ├── image_20260911_130931.png
│   ├── image_20260911_132149.png
│   ├── screenshot_2026-12-07_13-41-04.png
│   └── screenshot_2026-12-07_13-41-28.png
├── secrets/
│   ├── README.md
│   ├── common.yaml
│   └── install-key.sh
├── statix.toml
├── templates/
│   ├── c/
│   │   ├── CMakeLists.txt
│   │   ├── flake.nix
│   │   ├── shell.nix
│   │   └── src/
│   │       └── main.c
│   ├── esp32/
│   │   ├── arduino-cli.yaml
│   │   ├── flake.nix
│   │   ├── scripts.nix
│   │   ├── shell.nix
│   │   └── src/
│   │       └── src.ino
│   ├── generic/
│   │   ├── flake.nix
│   │   └── modules/
│   │       ├── hello.nix
│   │       └── parts.nix
│   ├── go/
│   │   ├── flake.nix
│   │   └── shell.nix
│   ├── godot/
│   │   ├── flake.nix
│   │   └── shell.nix
│   ├── lua/
│   │   ├── flake.nix
│   │   └── shell.nix
│   ├── nix/
│   │   ├── flake.nix
│   │   └── shell.nix
│   ├── node/
│   │   ├── flake.nix
│   │   └── shell.nix
│   ├── python/
│   │   ├── flake.nix
│   │   └── shell.nix
│   ├── rust/
│   │   ├── flake.nix
│   │   └── shell.nix
│   ├── typst/
│   │   ├── flake.nix
│   │   └── shell.nix
│   └── zig/
│       ├── flake.nix
│       └── shell.nix
└── todo.txt
```
<!-- TREE:END -->

---

## Hosts Comparison

| Specification / Layer        | Workstation (`desktop`)                                                  | Laptop (`laptop`)                                            |
| :--------------------------- | :----------------------------------------------------------------------- | :----------------------------------------------------------- |
| **Primary Target**           | High-performance workstation & gaming                                    | Ultraportable productivity & battery life                    |
| **Graphics Hardware**        | Dedicated NVIDIA GPU (Proprietary driver)                                | Integrated AMD Radeon Graphics                               |
| **Kernel & Modules**         | `linuxPackages_latest` with NVIDIA DRM & fbdev                           | `linuxPackages_latest` with `amdgpu` (Yellow Carp DMCUB fix) |
| **Power Management**         | AC performance governor, unthrottled                                     | TLP battery profiles, ASPM powersupersave, AMDGPU ABM        |
| **Display Manager**          | Ly TTY Login Manager                                                     | Ly TTY Login Manager                                         |
| **Bootloader**               | Limine (EFI), silent boot                                                | Limine (EFI), silent boot                                    |
| **Active Compositors**       | Hyprland, MangoWC                                                        | MangoWC (with local development wrapper)                     |
| **Hardware Quirks**          | ASUS WMI Bluetooth rfkill unblock service                                | DFU/Meshtastic serial udev rules, AMD firmware pin           |
| **AI Tooling**               | Pi Agent (with safety extensions)                                        | Pi Agent (with safety extensions)                            |
| **Networking & Sync**        | Tailscale mesh VPN, Syncthing (Documents)                                | Tailscale mesh VPN, Syncthing (battery-optimised)            |
| **Peripheral Stack**         | OpenLogi (Logitech HID++ GUI and background agent), DualSense PS5 driver | DFU / OpenOCD / Meshtastic serial udev permissions           |
| **Audio & Media**            | Low-latency PipeWire, MPV, Sonora                                        | Low-latency PipeWire, MPV, Sonora                            |
| **Flatpak & Sandboxed Apps** | Flathub, Sober (Roblox), Nuvio Desktop, Antra                            | Flathub, Sober (Roblox), Nuvio Desktop, Antra                |

---

## Wiki & Feature Guides

Comprehensive documentation, architecture references, and step-by-step workflow manuals are available in the **[NixConfig Wiki](docs/wiki/index.md)**:

| Feature / Subsystem          | Guide Link                                             | Description                                                                                                                                                                                         |
| :--------------------------- | :----------------------------------------------------- | :-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Learning Nix & NixOS**     | [learning-nix.md](docs/wiki/learning-nix.md)           | Staged reading path for the Nix language, store and CLI, NixOS modules, flakes, packaging and operations, with exercises against this repository and the traps worth knowing                        |
| **Wayland Compositors**      | [compositors.md](docs/wiki/compositors.md)             | Configuration guide for MangoWC (layouts, binds, OCR screenshot helper), Niri, Hyprland, Shikane display daemon, and Vicinae launcher                                                               |
| **Quickshell UI**            | [quickshell.md](docs/wiki/quickshell.md)               | Quickshell QML framework architecture, status bar widgets, multi-compositor routing, Command Centre, Lock Screen, and notification daemon                                                           |
| **Terminal Workflow**        | [terminal-workflow.md](docs/wiki/terminal-workflow.md) | Kitty single-instance server mode, Tmux multiplexer with Sesh and floating popups, Yazi file manager, Pet fuzzy snippets (`Ctrl+P`), modern coreutils aliases, Fish shell, and synced Atuin history |
| **Declarative Neovim**       | [neovim.md](docs/wiki/neovim.md)                       | Nightly Neovim wrapped by Nix, modular Lua in `nvim-src/`, language servers (`qmlls`, `zls`), Blink.cmp, formatters, and `:GenerateCompileFlags`                                                    |
| **Godot 4 and Rust**         | [godot.md](docs/wiki/godot.md)                         | Godot 4 with gdext, `cargo-watch`, GDScript tools, the external editor pipe, and GDScript LSP                                                             |
| **AI Development Tools**     | [ai-tools.md](docs/wiki/ai-tools.md)                   | Pi coding agent harness (`pi.nix`) with safety extensions and Bubblewrap jail                                                                                                                       |
| **Jujutsu Version Control**  | [jujutsu.md](docs/wiki/jujutsu.md)                     | Quick reference for the Jujutsu VCS: Git vs jj mental models, daily workflow, bookmarks, pushing/pulling, conflict resolution, and shell aliases                                                    |
| **Networking & Sync**        | [networking-sync.md](docs/wiki/networking-sync.md)     | Tailscale mesh VPN, battery-optimised peer-to-peer folder synchronisation with Syncthing, Atuin history sync and enrolment, systemd-resolved DNS-over-TLS, and iwd Wi-Fi                            |
| **Media & Audio Stack**      | [media-audio.md](docs/wiki/media-audio.md)             | MPV with Vulkan `gpu-next` pipeline and custom scripts, Zathura PDF reader with dark mode and SyncTeX Neovim jumping, PipeWire audio, `ytplay`, beets, and the Sonora player                        |
| **Firefox & Helium**         | [firefox.md](docs/wiki/firefox.md)                     | Custom `userChrome.css` styling, Sidebery vertical tab bar setup, startpage WebExtension, live CSS debugging, and Helium browser alternative                                                        |
| **ESP32 & Arduino**          | [esp32-arduino.md](docs/wiki/esp32-arduino.md)         | ESP32 toolchains, `arduino-cli`, `esptool`, Neovim Clangd LSP compilation database generation (`esp-gen-lsp`), and project templates                                                                |
| **WRAMP Toolchain**          | [wramp.md](docs/wiki/wramp.md)                         | Distrobox Ubuntu 22.04 container with `wasm`/`wlink`/`wobj`, the `wcc` compiler, the `wsim` Mono GUI simulator, `remote`/`down`, `trim`, WRAMPmon, and host launcher wrappers                       |
| **Gaming & Controllers**     | [gaming.md](docs/wiki/gaming.md)                       | Steam with Millennium skinning, Gamescope composited sessions, MangoHud overlay, and DualSense PS5 controller pairing via `dualsense-pair`                                                          |
| **Flatpak & Sandboxed Apps** | [flatpak.md](docs/wiki/flatpak.md)                     | Declarative Flatpak via nix-flatpak: Flathub remote, remote-backed apps such as Sober, GitHub-release bundle tracking for Nuvio Desktop and Antra, update behaviour, and troubleshooting            |
| **Frame Remote Desktop**     | [frame.md](docs/wiki/frame.md)                         | Nutanix Frame Desktop-as-a-Service client in an Ubuntu 24.04 Distrobox container: repacked `.deb`, host `frame` launcher, `frame://` SSO URL handling, audio passthrough, and USB redirection       |

---

## Installation

The automated installer is designed to run directly from an official NixOS Minimal Live ISO.

### 1. Boot NixOS Minimal ISO

Boot your target system using a NixOS Minimal Installation ISO and establish a network connection:

```bash
# Connect to Wi-Fi if using wireless
nmtui

# Verify internet connectivity
ping -c 3 1.1.1.1
```

### 2. Automated Bootstrap (`install.sh`)

Execute the bootstrap installer directly via `curl`:

```bash
# Interactive mode (prompts for host target, installation disk, and username):
curl -fsSL https://raw.githubusercontent.com/Ssnibles/NixConfig/HEAD/install.sh | sudo bash
```

#### Unattended One-Liners

You can perform completely unattended installations by passing arguments directly:

```bash
# Desktop Workstation install
curl -fsSL https://raw.githubusercontent.com/Ssnibles/NixConfig/HEAD/install.sh | \
  sudo bash -s -- --host desktop --disk /dev/nvme0n1 --user josh

# Laptop install
curl -fsSL https://raw.githubusercontent.com/Ssnibles/NixConfig/HEAD/install.sh | \
  sudo bash -s -- --host laptop --disk /dev/nvme0n1 --user josh
```

#### Useful Installer Flags

| Flag                    | Argument | Description                                                                                  |
| :---------------------- | :------- | :------------------------------------------------------------------------------------------- |
| `--host`                | `<host>` | Host to install. Any name works; a new one is created under `hosts` with the shared defaults |
| `--disk`                | `<path>` | Installation target drive (e.g., `/dev/nvme0n1`, `/dev/sda`)                                 |
| `--user`                | `<name>` | Primary username to configure (defaults to `josh`)                                           |
| `--copy-ssh-key`        | `<path>` | Local public key file to install into `~/.ssh/authorized_keys`                               |
| `--sops-key`            | `<path>` | Copy the shared sops age key into the new install (required)                                 |
| `--ssh-key-from-github` | `<user>` | Fetch and install public SSH keys from `github.com/<user>.keys`                              |
| `--skip-format`         | none     | Reinstall system packages while preserving disk partition tables                             |
| `--no-reboot`           | none     | Keep the installation mounted under `/mnt` after completion                                  |
| `--update`              | none     | Run `nix flake update` after cloning                                                         |
| `--overwrite`           | none     | Overwrite an existing `~/NixConfig` directory without prompting                              |
| `--log`                 | `<path>` | Installer log file (defaults to `/tmp/nixos-install.log`)                                    |
| `--dry-run`             | none     | Print planned commands without partitioning or writing to disk                               |
| `-y`, `--yes`           | none     | Skip the disk wipe confirmation                                                              |

The installer needs the shared sops age key because activation decrypts
`secrets/common.yaml`. Save the key from the password manager to a file and pass
`--sops-key <path>`, or enter the path when prompted. See
[`secrets/README.md`](secrets/README.md).

### 3. Manual Installation

To install manually from the ISO without the automated script:

```bash
# 1. Partition the target disk (GPT: 512MB EFI vfat, remainder ext4 nixos)
parted /dev/nvme0n1 -- mklabel gpt
parted /dev/nvme0n1 -- mkpart ESP fat32 1MiB 513MiB
parted /dev/nvme0n1 -- set 1 esp on
parted /dev/nvme0n1 -- mkpart nixos ext4 513MiB 100%

# 2. Format filesystems
mkfs.fat -F 32 -n EFI /dev/nvme0n1p1
mkfs.ext4 -L nixos -F /dev/nvme0n1p2

# 3. Mount filesystems
mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot
mount /dev/disk/by-label/EFI /mnt/boot

# 4. Clone NixConfig
mkdir -p /mnt/home/josh
git clone https://github.com/Ssnibles/NixConfig.git /mnt/home/josh/NixConfig
mkdir -p /mnt/etc
ln -sfn ../home/josh/NixConfig /mnt/etc/nixos

# 5. Pick a host name. A new name works too: the shared defaults apply until
#    you add machine specific settings to hosts/<host>/configuration.nix.
HOST=desktop
HOST_DIR=/mnt/etc/nixos/hosts/$HOST
mkdir -p "$HOST_DIR"

# 6. Generate the hardware config and the installer options. Both are picked up
#    automatically, and the hostname comes from the directory name.
nixos-generate-config --root /mnt --show-hardware-config > "$HOST_DIR/_hardware-generated.nix"
cat > "$HOST_DIR/_installer-options.nix" <<'EOF'
{ lib, ... }:
{
  username = lib.mkForce "josh";
}
EOF

# 7. Add a host configuration if this host has none
[[ -f "$HOST_DIR/configuration.nix" ]] || cat > "$HOST_DIR/configuration.nix" <<'EOF'
{ ... }:
{
  nixos.hostRole = "generic";
}
EOF

# 8. Stage the generated files so the flake sees them
git -C /mnt/home/josh/NixConfig add "hosts/$HOST"

# 9. Install the shared sops age key from the password manager
sudo install -Dm400 /path/to/sops-key.txt /mnt/var/lib/sops-nix/key.txt

# 10. Install NixOS and set password
nixos-install --flake "/mnt/etc/nixos#$HOST"
nixos-enter --root /mnt -- passwd josh

# 11. Reboot into new system
reboot
```

---

## Daily Workflow & Rebuilds

### Local development checkouts

The `mangowc-local`, `ytplay` and `pet` inputs default to the public `Ssnibles` forks, so a fresh clone evaluates and installs anywhere. When `~/mango`, `~/ytplay` or `~/Projects/pet` exists, `build.sh` and the `nixup` fish function add `--override-input` for them, so local commits are used. The Mango runtime wrapper additionally prefers `~/mango/result` for uncommitted iteration. To do the same by hand:

```bash
nh os switch -- --override-input mangowc-local "git+file://$HOME/mango"
nh os switch -- --override-input pet "git+file://$HOME/Projects/pet"
```

### Rebuild Tool (`build.sh`)

[`build.sh`](build.sh) rebuilds a host and commits the result with a conventional commit message that records the new generation. It prefers `jj` + `nh` when available and falls back to `git` + `nixos-rebuild`.

```bash
cd ~/NixConfig

# Rebuild + commit the current host (prompts for a message)
./build.sh

# Rebuild + commit another host
./build.sh laptop

# Rebuild with a conventional type, scope, and message
./build.sh -t feat -s hyprland -m "add custom workspace rules"
./build.sh laptop boot -t fix -s power -m "tune tlp battery thresholds"

# Rebuild for the current session only, without committing
./build.sh test -n

# Commit staged changes without rebuilding
./build.sh -b -m "docs: update system architecture details"
```

`host` defaults to the current hostname and `action` to `switch`. When run interactively it shows a short review and asks for confirmation before building — `-y`/`--yes` skips that, and `-e`/`--edit` opens the commit message in `$EDITOR`. `-n`/`--no-commit` skips the commit; `-b`/`--no-build` commits without rebuilding.

### Fish Abbreviations & Functions

Defined in [`modules/features/shell/shell.nix`](modules/features/shell/shell.nix):

| Shortcut     | Type         | Action / Expansion                                               |
| :----------- | :----------- | :--------------------------------------------------------------- |
| `rebuild`    | Alias        | `sudo nixos-rebuild switch --flake ~/NixConfig#<host>`           |
| `update`     | Alias        | `sudo nixos-rebuild switch --flake ~/NixConfig#<host> --upgrade` |
| `clean`      | Alias        | `nh clean all` (Automated generation cleanup)                    |
| `nixclean`   | Abbreviation | `sudo nix-collect-garbage --delete-older-than 30d`               |
| `y`          | Function     | Browse with yazi, then `cd` into the last directory              |
| `nixconf`    | Function     | Jump to `~/NixConfig` directory and print Git/jj status          |
| `nixup`      | Function     | Pull upstream changes and rebuild using `nh os switch`           |
| `mkcd <dir>` | Function     | Create directory `<dir>` and `cd` into it immediately            |
| `ta`         | Function     | Connect to or switch sessions using Sesh                         |

### Architecture Diagram Generator (`update_diagram.sh`)

Keep the interactive Mermaid system architecture diagram in sync with the filesystem automatically:

```bash
# Scan modules/ and update the Mermaid diagram in README.md
./assets/update_diagram.sh

# Verify whether the diagram is up to date (useful in CI / pre-commit)
./assets/update_diagram.sh --check
```

---

## Themes & Wallpaper Management

System styling is controlled centrally in [`modules/themes/`](modules/themes/). Selecting an active palette propagates colour variables (`bg`, `fg`, `accent`, `border`, `teal`, `purple`, etc.) and dark or light polarity into Quickshell, Vicinae, Neovim, Kitty, Foot, Tmux, Zellij, Fish/FZF, Atuin, jjui, Yazi, Sioyek, MPV, Zathura, Firefox, Helium, Hyprland, MangoWC and Niri.

### Colour Palettes

Set the active palette in a host configuration, or change the default in [`modules/themes/default.nix`](modules/themes/default.nix):

```nix
theme.active = "vague";
```

Palettes live in [`modules/themes/_palette.nix`](modules/themes/_palette.nix). Each scheme defines `variant` as `"dark"` or `"light"`, a `wallpaper` filename from `assets/wallpapers/`, and all 14 colour tokens as six-digit hex values without a leading `#`. New schemes can be added through `theme.schemes.<name>` and selected with `theme.active`.

The scheme variant drives every dark or light decision: `theme.variant` is the canonical polarity, `theme.isDark` derives from it, and it sets CSS `color-scheme`, GTK's dark preference and the desktop portal appearance used by libadwaita, Flatpak and other system-theme applications. The scheme wallpaper is exposed as `theme.wallpaper` and sets the default top-level wallpaper.

`theme.roles` derives Material 3-style surface, container, content, primary, secondary, tertiary, error, success, warning and inverse roles from each palette. These are exported to Quickshell as `surfaceContainer*`, `primaryContainer`, `contentPrimaryContainer`, `errorContainer` and related tokens, and to CSS as `--md-sys-color-*` variables, so selected and high-emphasis elements stand out from secondary content. Text and icon roles are contrast-adjusted to at least 4.5:1 against the highest surface container, and readable outlines to 3:1; decorative card borders keep the palette's subtle value.

#### Curated Palettes:

- **`vague`** and **`vague-light`**: Warm, low-contrast muted aesthetic in dark and light variants
- **`catppuccin-mocha`** and **`catppuccin-latte`**: Vibrant modern pastel themes
- **`gruvbox-dark`** / **`gruvbox-dark-hard`** / **`gruvbox-light-hard`**: Classic retro groove schemes
- **`rose-pine`** / **`rose-pine-moon`** / **`rose-pine-dawn`**: Minimalist Soho-inspired elegance
- **`default-dark`** / **`default-light`**: Clean neutral base palettes
- **`everforest-dark`** _(Default)_ / **`everforest-light`**: Natural, low-strain green hues
- **`tokyo-night`**, **`nord`**, **`dracula`**: Popular dark palettes
- **`solarized-dark`** / **`solarized-light`**: The classic Solarized pair

### Typography

Configured in [`modules/themes/default.nix`](modules/themes/default.nix) and shared by Kitty, Foot, Sioyek and Quickshell:

- **Sans-Serif**: `SF Pro Text` (Apple San Francisco Pro)
- **Monospace**: `Maple Mono NR NF`
- **Serif**: `Instrument Serif`

### Wallpapers

Wallpapers live in [`assets/wallpapers/`](assets/wallpapers/) and each palette declares its own `wallpaper` token. The top-level `wallpaper` option defaults to `config.theme.wallpaper`, so changing `theme.active` changes the wallpaper automatically. Sources and licences for the added wallpapers are listed in [`assets/wallpapers/SOURCES.md`](assets/wallpapers/SOURCES.md).

Override the wallpaper globally only when you want a fixed choice regardless of theme, for example in a host configuration:

```nix
theme.active = "vague";
wallpaper = "lighthouse.jpg";
```

Whenever compositors declare `wallpaperDestinations = [ "Pictures/wallpaper" ];`, Hjem links the chosen wallpaper into `~/Pictures/wallpaper`.

---

## Custom Flake Packages

This repository exports custom packages under `self.packages.${system}`:

- **`boilerplate`**: Python CLI utility for rapid scaffolding of features, hosts, and packages using the current module shape.
- **`dev-init`**: Scaffolds a project from a development-shell flake template in [`templates/`](templates/). It wraps `nix flake new` or `nix flake init`, copies the standalone project flake, and writes `flake.lock`. See [Development Shells](docs/wiki/dev-shells.md).
- **`dualsense-pair`**: Bluetooth helper script to scan, pair, trust, and configure Sony PlayStation 5 DualSense controllers. See [Gaming Guide](docs/wiki/gaming.md).
- **`html-server`**: High-performance Go web server with live reloading for quick local HTML/CSS previews.
- **`instrument-serif`**: Custom font derivation packaging Google's Instrument Serif.
- **`jm21-debloat`**: Disables unused packages on the FiiO JM21 digital audio player over adb, switches the Play Store stack on or off as a set, and re-enables everything with one command.
- **`maple-mono`**: Custom font derivation packaging Maple Mono.
- **`ntfy-done`**: Sends a notification through the self-hosted ntfy server with the exit status and duration of a finished command. The fish `done` function makes it a suffix: `nix build; done`. See [Terminal Workflow](docs/wiki/terminal-workflow.md#long-command-notifications-done).
- **`plsfail`**: Diagnostic utility that runs a command repeatedly in a loop until it encounters an error.
- **`sf-pro`**: Custom font derivation packaging Apple's San Francisco Pro font family.
- **`tuxedo`**: Rust-based `todo.txt` terminal UI client.

---

## Flake Templates & Development Shells

### Development Shells

Language toolchains live in each shell body under [`templates/<name>/shell.nix`](templates/), so each project pins its own compiler, language server and test runner. Each template directory is a standalone flake. A project created from a template has a single `nixpkgs` input and no dependency on this repository at run time. The repository imports the same `shell.nix` files, so `nix develop ~/NixConfig#rust` and a project's `nix develop` use the same definition.

A small set of cross-project tools is installed globally by [`modules/features/apps/development.nix`](modules/features/apps/development.nix): Python 3, uv, Typst, the Nix formatters and version control tools.

```bash
# Ad-hoc, from anywhere
nix develop ~/NixConfig#rust

# A Rust project with its own flake and lockfile
cargo new my-app
cd my-app
dev-init . -l rust
direnv allow

# A C project, using the starter files in the template
dev-init my-c-project -l c

# The repository's own shell
cd ~/NixConfig
nix develop
```

The available shells, adding a shell, per-project changes and pinning are covered in the [Development Shells Guide](docs/wiki/dev-shells.md). `dev-init --list` prints the shells and their first command.

The repository's `default` shell composes the `nix`, `lua`, `rust`, `typst`, `python` and `node` template shells, adds the repository tooling and pre-commit hook, and is what direnv loads in this checkout. `nix flake check` builds every shell, so a broken template fails the check.

### Formatting and hooks

`nix fmt` runs treefmt across Nix, Lua, Python, and shell files. The same wrapper is installed as a pre-commit hook, so `git commit` formats and checks the staged files locally. `nix flake check` runs the treefmt and pre-commit checks too, which keeps the workflow usable when GitHub Actions is unavailable.

Generated host files such as `_hardware-generated.nix` and `_installer-options.nix` are excluded from formatting.

### Generic Dendritic Template (`generic`)

Scaffold a clean, minimal dendritic flake configuration:

```bash
mkdir my-flake && cd my-flake
nix flake init -t github:Ssnibles/NixConfig#generic
```

---

## Scaffolding with `boilerplate`

The `boilerplate` CLI creates new features, hosts, and packages using the current module shape:

```bash
# List all available module kinds and templates
boilerplate -l

# Scaffold a feature in modules/features/apps/
boilerplate feature obsidian -t app

# Scaffold a feature in another area
boilerplate feature display-sync -t service --area desktop-env

# Scaffold a new host configuration
boilerplate host server-node

# Scaffold custom packages
boilerplate package my-daemon -t python    # Python 3 binary script
boilerplate package my-crate -t rust       # Rust buildRustPackage derivation
boilerplate package custom-tool -t stdenv  # stdenvNoCC derivation
```

---

## Initialising Language Projects with `dev-init`

`dev-init` scaffolds a project from a shell template. The project gets `flake.nix`, `.envrc` and, after `nix flake lock`, `flake.lock`. The flake has a single `nixpkgs` input and a `shell.nix` you can edit directly; a small set of cross-project tools is also installed globally. The Rust, Python, Node, Go, Zig, Nix, Lua, and Typst templates are flake-only, so create the source files first. The `c` and `esp32` templates include a starter project.

```bash
# Rust: create the package first
cargo new my-app
cd my-app
dev-init . -l rust

# C: the template includes starter files
dev-init my-c-project -l c
```

It is a thin wrapper around the standard commands:

```bash
nix flake init -t ~/NixConfig#rust   # inside an existing project
nix flake lock
```

The project is a normal flake with a single `nixpkgs` input and a `shell.nix` you can edit directly. `nix flake update nixpkgs` moves the pin. See the [Development Shells Guide](docs/wiki/dev-shells.md).

```bash
# List the shells and their first command
dev-init --list

# Rust: let Cargo create the package first
cargo new my-app
cd my-app
dev-init . -l rust
direnv allow
cargo run
```

The shells are `c`, `esp32`, `go`, `godot`, `lua`, `nix`, `node`, `python`, `rust`, `typst`, and `zig`, taken from [`templates/*/shell.nix`](templates/). `dev-init --list` and the repository's `devShells` both read those directories.

An embedded project uses the same command:

```bash
dev-init blink -l esp32
cd blink
direnv allow
esp-init        # once, to fetch the ESP32 core
esp-compile
esp-upload
esp-monitor
esp-gen-lsp    # compile_commands.json for clangd
```

The ESP32 board index and cores live inside the project, so the core version is part of the project. See the [ESP32 & Arduino Guide](docs/wiki/esp32-arduino.md) for board targets and flashing.

Use `--dry-run` to preview the commands, `--git` to run `git init`, `--no-lock` to skip the lock, and `-c/--config` to point at a checkout other than `~/NixConfig`. Existing files are never overwritten, so it is safe to run in an existing project.

Language boilerplate comes from the language's own scaffolder: `cargo new`, `uv init`, `pnpm create vite`, `go mod init`, or `zig init`. The `c` and `esp32` templates include a small starter project because those languages have no standard scaffolder.

See the [Development Shells Guide](docs/wiki/dev-shells.md) for the command reference, the shell fields, and how to add a shell.

---

## Troubleshooting & Maintenance

### Evaluating Flake Outputs

Validate syntax and configuration evaluation before rebuilding:

```bash
NIXPKGS_ALLOW_UNFREE=1 nix flake check --impure
```

### System Rollbacks

If a rebuild introduces regressions, instantly revert to a previous generation:

```bash
# Roll back the running system
sudo nixos-rebuild switch --rollback

# Or select an earlier generation from the Limine boot menu on startup
```

### Systemd & Service Logs

Inspect background services and desktop daemons:

```bash
# Inspect boot errors detected on login
journalctl -b -p err

# View Vicinae launcher server logs
journalctl --user -u vicinae-server -f

# View Shikane display manager daemon logs
journalctl --user -u shikane -f

# View Syncthing synchronisation logs
journalctl --user -u syncthing -f

# Follow Wayland session output
journalctl --user -u wayland-session -f
```

---

## Learning Resources

The full reading path is in **[Learning Nix, NixOS & the Flake Ecosystem](docs/wiki/learning-nix.md)**. It stages the Nix language, the CLI and store, the NixOS module system, flakes, packaging and operations, with an exercise at each step and a list of traps worth knowing.

If you only want the three starting points:

- [Nix language basics](https://nix.dev/tutorials/nix-language): syntax and evaluation.
- [Nix first steps](https://nix.dev/tutorials/first-steps/): shells, scripts and pinning.
- [Module system deep dive](https://nix.dev/tutorials/module-system/deep-dive): how this repository is wired.

For quick lookups, [Noogle](https://noogle.dev/) searches `lib.*` and `builtins.*`, and [search.nixos.org](https://search.nixos.org/) covers packages and options.

---

<div align="center">

_Configured and maintained by [Josh](https://github.com/Ssnibles)._

</div>
