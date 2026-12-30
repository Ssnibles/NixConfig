# Wayland Compositors Guide: MangoWC, Niri, Hyprland & Display Daemons

This guide documents the Wayland compositors configured in NixConfig, their layout paradigms, keybindings, display profile management (Shikane), and application launching (Vicinae).

---

## Compositor Overview

NixConfig supports three modern Wayland compositors tailored to different productivity styles and hardware targets:

| Compositor | Paradigm | Primary Host Target | Key Characteristics | Nix Module Path |
| :--- | :--- | :--- | :--- | :--- |
| **MangoWC** | DWM / Master-Stack & Dwindle | `laptop` / `desktop` | Ultra-lightweight, tag-based workspaces, trackpad gestures, OCR screenshots | `modules/features/desktop-env/mangowc/` |
| **Niri** | Infinite Horizontal Strip | `laptop` | Scrollable tiling, column grouping, Quickshell vertical sidebar | `modules/features/desktop-env/niri/` |
| **Hyprland** | Dynamic Tiling & Floating | `desktop` | Smooth animations, Lua configuration, multi-monitor gaming | `modules/features/desktop-env/hyprland/` |

---

## 1. MangoWC (Default Lightweight Compositor)

MangoWC is a lightweight, DWM-inspired Wayland compositor built on wlroots. It is the default daily driver on the `laptop` host and supported on `desktop`.

### Configuration Architecture

- **`config.toml`**: Core options (border width, inner/outer gaps, mouse focus, master window ratio). Symlinked to `~/.config/mango/config.toml`.
- **`binds.toml`**: Complete keybinding definitions, trackpad gestures, and scratchpad management.
- **`variables.toml`**: Reusable `[var]` values for the modifier key, programs, step sizes, gaps and layouts, expanded as `$name` in the other files.
- **`colours.toml`**: Generated declaratively by Hjem from `config.theme.colours` (`focus_color`, `border_color`).
- **`mango-dev` Wrapper**: When `features.mangowc.local = true` is set, the system wraps `mango` and `mmsg` to check `/home/josh/mango/result/bin/` first. This enables instant iteration on local compositor source code via `nix build` without requiring a full `nixos-rebuild`.

Mango expands `$name` and `${name}` in option values and bind keys, so `variables.toml` is sourced first and the other files refer to entries such as `$mod`, `$term` and `$resize_step`.

### Keybindings & Workflows

#### Application Launching & Shell Controls
- **`SUPER + Return`**: Launch Kitty terminal in shared single-instance mode (`kitty --single-instance`)
- **`SUPER + Space`**: Toggle Vicinae application launcher (`vicinae toggle`)
- **`SUPER + Shift + v`**: Open the Vicinae clipboard picker, or close it if it is already open (`vicinae deeplink 'vicinae://launch/clipboard/history?toggle=true'`)
- **`SUPER + d`**: Toggle Quickshell Command Centre dashboard
- **`SUPER + Shift + Space`**: Toggle the Quickshell launcher
- **`SUPER + Alt + L`**: Lock screen via Quickshell lockscreen
- **`SUPER + e`**: Open Yazi file manager in Kitty
- **`SUPER + g`**: Toggle Quickshell top status bar

#### Window Management & Layouts
- **`SUPER + q`**: Close active window (`killclient`)
- **`SUPER + f`**: Toggle fullscreen
- **`SUPER + c`**: Toggle floating mode
- **`SUPER + r`**: Switch layout to **Dwindle**
- **`SUPER + t`**: Switch layout to **Tile** (master/stack)
- **`SUPER + m`**: Switch layout to **Monocle** (single focused window)
- **`SUPER + p`**: Switch layout to **Scroller**
- **`SUPER + Tab`**: Cycle through available layouts

#### Directional Focus & Window Swapping (Vim & Arrow Keys)
- Focus window: **`SUPER + h/j/k/l`** or **`SUPER + Left/Down/Up/Right`**
- Move/Exchange window: **`SUPER + Shift + h/j/k/l`** or **`SUPER + Shift + Arrows`**
- Resize window: **`SUPER + Ctrl + h/j/k/l`** (expands/shrinks by 50px)
- Monitor focus: **`SUPER + Alt + h/j/k/l`**
- Send window to monitor: **`SUPER + Shift + Ctrl + h/j/k/l`**

#### Workspaces (Tags 1 through 10)
- **`SUPER + 1..0`**: View tag 1 through 10
- **`SUPER + Shift + 1..0`**: Move focused window to tag
- **`SUPER + Ctrl + 1..0`**: Move focused window to tag silently without following

#### Scratchpads & Special Workspaces
- **`SUPER + w`**: Toggle special scratchpad tag
- **`SUPER + Shift + w`**: Move window to special scratchpad tag
- **`SUPER + Ctrl + w`**: Move window to special tag silently
- **`SUPER + i`**: Minimise window to scratchpad
- **`SUPER + Shift + i`**: Restore minimised window
- **`Alt + z`**: Toggle floating scratchpad

#### Trackpad Gestures
- **3-Finger Swipe Left / Right**: Switch to adjacent workspace tag (`viewtoleft` / `viewtoright`)
- **3-Finger Swipe Up**: Toggle jump
- **3-Finger Swipe Down**: Toggle special scratchpad workspace

### Screenshots and OCR

Screenshots are drawn and captured by the Quickshell overlay
(`modules/features/desktop-env/quickshell/config/screenshot/`), not by a
compositor script. The bindings are the same on every compositor:

- **`SUPER + s`**: Whole screen, saved and copied
- **`SUPER + Shift + s`**: Select an area, saved and copied
- **`SUPER + Ctrl + s`**: Select an area, copy the recognised text

How it works:

1. **Freeze**: `grim` captures the output under the pointer once. The overlay then draws that still frame, so video, animations and the cursor cannot change what you selected. The whole-screen binding skips the drawing and saves the frame directly.
2. **Selection**: drag a box, click a window to take the whole window, or pick Output for the full screen. Window bounds come from `mmsg get all-clients`, so snapping to a window does not depend on pixel-perfect dragging.
3. **Finish**: the frozen frame and a device-pixel crop go to `qs-screenshot`, which crops with ImageMagick, saves under `~/Pictures/Screenshots`, and copies the PNG or the OCR text.

Only MangoWC exposes client geometry, so window snapping is MangoWC-only. Dragging and Output work on Hyprland and Niri too, and the overlay covers the display under the pointer rather than every output.

---

## 2. Niri (Scrollable Tiling Compositor)

Niri (`modules/features/desktop-env/niri/`) is an infinite-strip scrollable-tiling Wayland compositor.

### Window Layout Model

- Windows open as vertical columns along an infinite horizontal strip.
- Windows never overlap, and navigating horizontally smoothly scrolls the desktop across columns.
- Multiple windows can be grouped vertically inside a single column.

### Shell & Bar Integration

- Paired with **`bar.qml`** in vertical left/right sidebar mode powered by Quickshell.
- Communicates with **`NiriService.qml`** (via **`WmService.qml`**) using `niri msg --json event-stream`, providing live workspace, layout, and window title telemetry.

### Theming

`config.kdl` includes a generated `theme.kdl` that sets the overview backdrop and focus-ring colours from `config.theme.colours`. Niri merges the included sections with the live-linked config, so palette changes arrive on the next rebuild without editing `config.kdl`.

---

## 3. Hyprland (Dynamic Workstation Compositor)

Hyprland (`modules/features/desktop-env/hyprland/`) is configured primarily on the `desktop` host for NVIDIA gaming and multi-monitor productivity.

### Architecture

- **`hyprland.lua`**: The compositor configuration is defined in Lua, leveraging modular tables for input, general layout, decorations, animations, and window rules.
- **Dynamic Theming**: Colour variables from `config.theme.colours` are passed directly into Hyprland's border and gradient options. The shared `swaybg` user service renders the theme's store wallpaper, restarts when the wallpaper changes on rebuild, reloads Mango's configuration, and refreshes Quickshell after the Hjem wallpaper link updates.
- **Environment Isolation**: `XDG_CURRENT_DESKTOP = "Hyprland"` and `QS_BAR = "hyprland"` are set strictly within Hyprland's internal environment (`hl.env`), preventing cross-compositor variable pollution into the global systemd user profile.
- **Keybinding Collision Resolution**: `SUPER + Alt + l` is reserved for locking the screen via Quickshell, while moving the active window to the right monitor is bound to `SUPER + Ctrl + Alt + l`.
- **Display Server**: Runs with full DRM kernel modesetting and Wayland flags configured for NVIDIA GPUs (`nvidia.nix`).

---

## 4. Multi-Monitor Display Profiles (Shikane)

Multi-monitor display geometry is managed dynamically by **Shikane** (`modules/features/desktop-env/shikane/default.nix`), running as a systemd user service (`shikane.service`).

Whenever displays are connected or disconnected, Shikane detects the hardware identifiers and automatically applies the matching profile from `~/.config/shikane/config.toml`:

1. **`dual_laptop_external`**:
   - Matches external HDMI or DisplayPort monitors (`HDMI.*`, `DP.*`).
   - Positions external monitor at `0,0` (top/primary) at preferred resolution.
   - Positions internal laptop panel (`eDP-1`, 1920x1200) below at `0,1440`.
   - Sends desktop notification via `notify-send`.
2. **`laptop`**:
   - Matches standalone laptop panel (`eDP-1`).
   - Activates native 1920x1200@60Hz at `0,0`.
3. **`fallback`**:
   - Auto-enables any connected display at scale 1.0.

---

## 5. Vicinae Application Launcher Daemon

Application launching is handled by **Vicinae** (`modules/features/desktop-env/vicinae/default.nix`).

- **Daemon Architecture**: Runs as a background systemd user service (`vicinae-server.service`) on `wayland-session.target`.
- **Instant Launch**: Pressing **`SUPER + Space`** executes `vicinae toggle`, instantly raising the layer-shell overlay without process startup latency.
- **Theme Matching**: The launcher theme (`~/.local/share/vicinae/themes/nixconfig.toml`) is generated declaratively with background, border, and accent colours from the active theme.
- **Central Clipboard History Manager**: Vicinae manages all clipboard operations via its native `clipboard` extension:
  - **Global Hotkey**: Pressing **`SUPER + Shift + v`** in any compositor (MangoWC, Hyprland, Niri) opens the picker with `vicinae deeplink 'vicinae://launch/clipboard/history?toggle=true'`. The deeplink enters the command directly on the running server, and `toggle=true` closes the picker on a second press. Vicinae only shows the window once the picker view is built, so the first press has a short delay before the card appears.
  - **Search & Pinned Favorites**: `clipboard:history` is pinned to `"favorites"` in `~/.config/vicinae/settings.json`, making recent copies accessible immediately when opening the launcher with `SUPER + Space`.
  - **Single Picker**: The native `clipboard` extension is the only history. The former `cliphist` watchers and the `vicinae-clipboard-history` dmenu script are gone, so no second `cliphist` database or extra clipboard reader competes with it.
- **Input Server**: Pasting needs a synthetic keypress, so `vicinae-input-server` opens `/dev/uinput`, which NixOS leaves root-only. It runs through a `security.wrappers` entry with `cap_dac_override+ep`, and the service sets `VICINAE_INPUT_SERVER_BIN=/run/wrappers/bin/vicinae-input-server`. Without that wrapper the server reports no injection capability and silently falls back to copy.
- **Return Key**: Enter runs the command's default action, which is Paste once injection works: the entry is copied, the window closes and the paste key goes to the previous window. Vicinae sends `Ctrl+Shift+V` to terminals and `Ctrl+V` to everything else.
