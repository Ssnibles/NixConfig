# Terminal Workflow: Kitty, Tmux, Yazi, Navi & Shell Environment

This guide documents the terminal environment in NixConfig, covering the Kitty terminal emulator, Tmux multiplexer, Yazi file manager, Navi cheatsheet picker, and the Fish shell with Starship prompt and synced Atuin history.

---

## Overview

The terminal environment is engineered for low latency, memory efficiency, and fast navigation:

| Layer | Component | Key Highlights | Configuration File |
| :--- | :--- | :--- | :--- |
| **Terminal** | **Kitty** | Single-instance server mode, shared GPU sprite cache, Maple Mono font | `modules/features/apps/kitty.nix` |
| **Alternative** | **Foot** | Lightweight Wayland native terminal | `modules/features/apps/foot.nix` |
| **Multiplexer** | **Tmux** | Backtick prefix, Sesh session picker, resurrect path sanitiser, floating popups | `modules/features/shell/tmux.nix` |
| **Multiplexer (Alt)** | **Zellij** | Locked mode with a backtick leader, custom Rust WASI status bar (`zjbar`) and command palette (`zjcmd`), seeded plugin permissions | `modules/features/shell/zellij.nix` |
| **File Manager** | **Yazi** | Async Rust file manager, palette-themed, image previews, Neovim bulk rename | `modules/features/apps/yazi.nix` |
| **Cheatsheets** | **Navi** | Fuzzy command cheatsheet insertion bound to `Ctrl+P` | `modules/features/shell/navi/default.nix` |
| **Coreutils** | **eza, bat, ripgrep, fd** | `ls`, `cat`, `grep`, and `find` mapped to Rust tools; GNU originals stay reachable | `modules/features/shell/shell.nix` |
| **Shell** | **Fish 4+** | 5-minute cached FZF search (`__fzf_cache_fd`), Starship prompt | `modules/features/shell/shell.nix` |
| **History** | **Atuin** | Synced history on the self-hosted server, Up-arrow search | `modules/features/shell/atuin.nix` |

---

## Modern coreutils replacements

`modules/features/shell/cli.nix` installs the tools and `modules/features/shell/shell.nix` maps the familiar names onto them. Only interactive fish sessions are affected, so scripts and remote sessions keep the GNU utilities, and `command <tool>` at the prompt always reaches the original.

| Replaces | Tool | Notes |
| :--- | :--- | :--- |
| `ls`, `tree` | **eza** | Directories first. Long views add Git status and ISO dates. `l`, `ll`, `la`, and `lt` are separate aliases so extra flags stay out of the short listing. |
| `cat` | **bat** | `cat` runs `bat --style=plain --paging=never` so it still concatenates. Bare `bat` keeps line numbers and headers. |
| `find` | **fd** | Recursive and `.gitignore` aware by default. |
| `grep` | **ripgrep** | Recursive by default and skips ignored files. |
| `du` | **dust** | Sorted bar chart of directory sizes. |
| `df` | **duf** | Grouped, coloured mount table. |
| `ps` | **procs** | Process table with readable CPU and memory columns. |
| `diff` | **difftastic** | Structural, syntax-aware diff, invoked as `difft`. |
| `xxd` | **hexyl** | Coloured hex viewer. |
| `man` | **tealdeer** | `man <tool>` shows the tldr page and falls back to the real man page when there is none. |
| `ping` | **gping** | Live latency graph. `-c`, `-W`, `-i` and friends fall back to the real ping. |
| `sed` | **sd** | Find and replace with different syntax, so it is installed but not aliased. |
| `watch` | **viddy** | Coloured snapshots with history, installed but not aliased. |
| `tar`, `zip`, `unzip` | **ouch** | Installed but not aliased; use `ouch compress` and `ouch decompress`. |

Alias flags do not always match GNU. `grep -r`, `find -name`, `ps aux`, and `du -sh` are GNU spellings; use `rg <pattern>`, `fd <pattern>`, `procs`, and `dust` instead, or prefix with `command` to reach the original.

Two environment variables keep the output in line with the rest of the system:

- `BAT_THEME=ansi` makes bat follow the terminal palette, so syntax highlighting tracks whichever theme is active.
- `EZA_ICONS_AUTO=1` shows icons only when the terminal reports support, keeping piped output and dumb terminals clean.

---

## Kitty Terminal Emulator

Kitty is the default terminal emulator across all hosts, configured with optimisations for memory conservation and Wayland integration.

### Single-Instance Server Mode

By default, opening multiple terminal windows typically spawns separate processes, each allocating duplicate GPU texture memory and font caches. In NixConfig:

- Kitty runs in **single-instance server mode** via the `kitty --single-instance` flag (used in desktop launchers, compositor window bindings, and scripts).
- `allow_remote_control socket-only` enables a secure Unix domain socket, allowing new windows to attach to the running process without opening terminal control to internal processes.
- Memory consumption per additional window is drastically reduced because all windows share a single GPU texture cache.

### Memory & Performance Capping

- **Scrollback Buffer**: Capped to 2,000 lines (`scrollback_lines 2000`). Separate pager scrollback history buffer is disabled (`scrollback_pager_history_size 0`) to prevent RAM bloat during long sessions.
- **Image Cache Limit**: Capped to 16 MB (`max_image_bytes 16777216`), keeping the kitty graphics protocol cache lean.
- **Rendering**: Canvas max size set to 4096, synced to monitor refresh rate. Audio bell disabled.

### Styling & Typography

- **Font**: Maple Mono (`Maple Mono NR NF`) at 12pt, with block cursor and 10px horizontal/vertical padding.
- **Palette Tokens**: All 16 ANSI colours and window backgrounds (`bg`, `fg`, `accent`, `border`, `selection`) are generated dynamically from the active theme palette (`config.theme.colours`).

---

## Tmux Multiplexer & Session Management

Tmux is managed via `modules/features/shell/tmux.nix` and runs as an automated systemd user daemon (`tmux.service`), keeping sessions alive across graphical logout or compositor restarts.

### Core Configuration

- **Prefix Key**: Backtick (`` ` ``). Pressing backtick twice sends a literal backtick.
- **Base Index**: 1 (windows and panes start counting at 1 instead of 0).
- **Default Shell**: Unstable Fish 4+.
- **Vi Mode**: Full vi keybindings enabled in copy mode and status line.

### Sesh Session Manager

Tmux integrates with [Sesh](https://github.com/joshmedeski/sesh) for smart session switching:

- **`Prefix + K`**: Opens a floating interactive popup (`tmux-sesh-picker`) powered by FZF:
  - `Ctrl+A`: Show all sessions
  - `Ctrl+T`: Show active Tmux sessions
  - `Ctrl+G`: Show configuration directories
  - `Ctrl+X`: Show Zoxide directory history
  - `Ctrl+F`: Find Git repositories under home directory
  - `Ctrl+D`: Kill selected session or remove Zoxide entry
- **`Prefix + Shift+Tab` (`BTab`)**: Instantly toggles to the previous session via `sesh last` (symmetrical with `Prefix + Tab` for `last-window`).
- **Fish Helper `ta`**: Terminal command running `sesh connect` with interactive fuzzy search.

### Interactive Navigation & Popups

- **`Prefix + e`**: Toggles a floating **Yazi** file manager popup at the current pane's path (press `Prefix + e` again to close/dismiss, or `q` to quit). Matches `<leader>e` in Neovim and `Super+e` in desktop compositors.
- **`Prefix + g`**: Toggles a floating Jujutsu TUI (`jjui`) popup taking 85% of the screen (press `Prefix + g` again to close/dismiss, or `q` to quit). Matches `<leader>gg` in Neovim.
- **`Prefix + t`** (or `Prefix + P`): Opens `floax`, a floating terminal scratchpad (matches `<leader>t` in Neovim).
- **`Prefix + /`**: Instantly begins reverse incremental search in scrollback history (`?` in copy mode).
- **`Prefix + o`**: Opens `tmux-window-picker`, a floating interactive FZF popup listing all windows across all sessions with a live preview pane.
- **`Prefix + u`**: Triggers `extrakto` to search and copy URLs, file paths, and hashes from the screen.
- **`Prefix + q`**: Display pane numbers overlay in accent colours for 3 seconds (type number to jump directly to pane).
- **`Prefix + x`**: Kill current pane without confirmation prompt.
- **`Prefix + X`**: Kill current session with confirmation (smoothly jumps to next session).
- **`Prefix + v` / `Prefix + s`**: Split horizontally / vertically preserving current path.
- **`Prefix + _` / `Prefix + \`**: Full-span horizontal split across entire window width / full-span vertical split across entire height.
- **`Prefix + J` / `Prefix + j`**: Interactively select and join a window horizontally / vertically.
- **`Prefix + C-k`**: Hard terminal reset and scrollback history wipe.
- **`Prefix + H / L`** (or `Prefix + Alt + h/j/k/l`): Resize active pane split (repeatable).
- **`Alt + 1..9`**: Directly jump to windows 1 through 9.
- **`Alt + h/j/k/l`**: Move between panes without pressing the prefix key.
- **`Prefix + a`**: Toggles Alt-Passthrough mode, letting `Alt + h/j/k/l` pass through to Neovim (for `mini.move` line shifting).
- **Mouse & Selection**: Double-click selects word (with path/kebab awareness) and copies directly to Wayland clipboard; Triple-click copies line; Drag copies without closing copy-mode.

### Resurrect Store Path Sanitiser (`tmux-resurrect-save`)

On NixOS, running binaries have nix store paths like `/nix/store/abc123...-neovim-0.10.0/bin/.nvim-wrapped`. When `tmux-resurrect` snapshots sessions, these transient store paths get saved. After a system upgrade or garbage collection, restoring the session fails because the old store path no longer exists.

NixConfig includes a custom wrapper script `tmux-resurrect-save`:
1. Strips `/nix/store/.../bin/` prefixes and wrapped binary names (`.nvim-wrapped` -> `nvim`, `.vi-wrapped` -> `vi`, `.bat-wrapped` -> `bat`).
2. Strips temporary Neovim `--cmd lua ...` arguments.
3. Cleans 0-byte corrupt save files.
4. Falls back to the latest valid save (>250 bytes) if a blank bootstrap session was written.
5. Keybindings: `Prefix + S` to save, `Prefix + R` to restore.

---

## Zellij Workspace Multiplexer & Custom WASI Plugins

Zellij is the alternative workspace multiplexer: locked by default, with a backtick leader and one bar row above every tab. The full reference, including the keymap and the palette mapping, is in the [Zellij guide](zellij.md). The configuration itself is split into files:

| File | Purpose |
| :--- | :--- |
| `modules/features/shell/zellij.nix` | Builds the wasm plugins and writes the config, keymap, theme, layout and `za` helper. |
| `modules/features/shell/zellij/config.kdl` | Options, plugin configuration and the preset, theme and layout names. |
| `modules/features/shell/zellij/keybinds.kdl` | The whole keymap as a Zellij keybind preset named `nixos`. |
| `modules/features/shell/zellij/theme.kdl` | The `nixos` theme, built from `config.theme.colours`. |
| `modules/features/shell/zellij/layout.kdl` | The tab template (bar row plus panes) and the swap layouts. |

The KDL files are templates with `@token@` placeholders, filled in by `zellij/_render.nix`. They stay readable as KDL and can be checked with `zellij setup --check`.

### Custom WASI Plugins

Both plugins now build against `zellij-tile` 0.46 and share `src/lib.rs` for palette parsing, ANSI styling, grapheme-aware fitting and fuzzy matching.

- **`zjbar` (`src/main.rs`)**: single-row status bar showing the leader pill, the session name, the tab list and the focused pane's live working directory on the right. The cwd comes through the plugin API, so it follows pane focus. Each segment carries its own foreground and background, and segments are measured in display columns, not chars, so wide characters no longer shift the right-hand side. Long paths collapse to `~` and keep their tail.
- **`zjcmd` (`src/bin/zjcmd.rs`)**: floating command palette for `leader :`, with a fuzzy filter and argument prompts, plus a session picker for `leader S` that lists live and resurrectable sessions.

### Plugin permissions

Zellij caches plugin permission grants against the absolute `.wasm` path, so a rebuilt plugin would normally prompt again. The module writes `~/.cache/zellij/permissions.kdl` with the same store paths it puts in `config.kdl`, and copies it rather than symlinking it, because Zellij rewrites the file when permissions change.

## Yazi Terminal File Manager

Yazi is configured in `modules/features/apps/yazi.nix` and is available from the shell (`y`). Its theme is generated from `config.theme.colours`, so it follows the active scheme. It is intentionally **not** the default `inode/directory` handler: that is Thunar (`modules/features/apps/media.nix`), so graphical applications asking the session to open or reveal a folder always get a window instead of trying to spawn a terminal app and hanging.

Hidden entries are off by default; press `.` to show them. Pane borders, tabs, modes, the status bar, popups and file colours all come from the palette. Navigation keeps the stock vim motions, so `l` only enters a directory and never opens a file.

### Custom Opener Rules

> **yazi 25+ gotchas:** path placeholders are `%s` / `%s1` / `%S` etc. — the
> old `$@` form is no longer substituted and expands to nothing (so `nvim "$@"`
> opened the *cwd* instead of the file). The listing section is `[mgr]`, **not**
> `[manager]`; everything under the old name is silently ignored.

```toml
[opener]
edit = [
  { run = "${EDITOR:-nvim} %s", block = true, desc = "Edit in $EDITOR" }
]
imv = [
  { run = "imv-dir %s", orphan = true, desc = "Open images with imv-dir" }
]

[open]
prepend_rules = [
  { mime = "image/*", use = "imv" },
  { mime = "text/*", use = "edit" },
  { mime = "application/{json,ndjson,javascript,yaml,toml,xml,x-shellscript}", use = "edit" },
  { mime = "inode/empty", use = "edit" }
]

[mgr]
ratio             = [ 1, 4, 3 ]
linemode          = "size"
show_hidden       = false
show_symlink      = true
sort_by           = "natural"
sort_sensitive    = false
sort_dir_first    = true
scrolloff         = 5
```

### Keybindings & Behaviour

- **Enter / `o`**: Open the selected file with its configured opener (Neovim for text/code, imv for images).
- **`.`**: Toggle hidden files and directories.
- **`e`**: Open the hovered file (`open --hover`).
- **`E`**: Open the current directory as a project in Neovim (`shell 'nvim .' --block`).
- **`R`**: Select files with `Space`, then `R`. Yazi writes the selected names to a temporary file, opens it in Neovim (`block` opener), and applies the edited names when the buffer is closed.
- **`y`**: Fish function that runs `yazi --cwd-file`, then `cd`s the shell into the last directory browsed. Pass a path (`y ~/src`) to start there.
- **SUPER + e**: Compositor keybinding launching `kitty --single-instance -e yazi`.

---

## Navi Cheatsheet Manager

Navi is a command-line cheatsheet picker (an actively maintained Rust alternative to the now-idle `pet`) configured in `modules/features/shell/navi/default.nix`.

### Fish Interactive Picker (`Ctrl + P`)

Pressing `Ctrl + P` in any interactive Fish session opens navi's FZF picker. Selecting a cheat inserts the command into the active prompt line for editing or immediate execution, then asks for each `<variable>`. A default is offered as a one-entry suggestion list: press Enter to keep it, or type to replace it. Variables without a default start with an empty query.

Each row shows the command, then its tags, then the description, so the thing you are choosing leads the line. fzf searches all three fields, so a tag or a word from the description still filters the list, and `--no-hscroll` keeps rows aligned instead of scrolling to a match in the hidden tail. The picker runs full screen with the search line pinned to the bottom, and fzf's border, padding and margin are dropped so it sits flush in the pane. The preview sits on the right and wraps the full command to the pane width, with the description in dim text below it; `Ctrl-/` toggles the preview. The variable prompt is a second fzf run: `finder.overrides_var` drops `--select-1` (otherwise a lone suggestion is accepted without asking), hides the empty result list, and removes the preview border so the snippet, the filled variables and the input line read as one form.

### Tmux Popup (`Prefix + Ctrl-g`)

`Prefix + Ctrl-g` (bound in `modules/features/shell/tmux.nix`) opens the same picker in a floating `tmux display-popup` and pastes the chosen cheat — unexecuted — into the pane that opened the popup for in-place editing. Because it shells out to navi rather than the shell widget, it works from any pane, including remote SSH sessions and from inside editors.

### Declarative Cheatsheet Library (`~/.config/navi/`)

The library is **declared in Nix**, not edited with an editor. `modules/features/shell/navi/_snippets.nix` defines every cheat as typed Nix data and renders it to navi `.cheat` files under `~/.config/navi/cheats/` (`core`, `nix`, `git`, `jj`, `tmux`, `files`, `system`, `mango`, `on-demand`); `~/.config/navi/config.yaml` points navi at that directory. The generated files are read-only store symlinks, so add or change cheats in the Nix module and rebuild.

Placeholders use navi's `<name>` syntax; a default is supplied by a following `$ name: echo 'default'` suggestion line. Defaults that were themselves shell commands, such as `$(git branch --show-current)`, become `$ name: git branch --show-current` so navi evaluates them for suggestions.

Representative cheats by category:
- **Nix / NixOS**:
  - `nh os switch` - Fast system switch
  - `nh clean all --keep <n>` (default `10`) - Garbage collect, keeping the last N generations
  - `cd ~/NixConfig && nix flake update <input>` (default `nixpkgs-unstable`) - Update a single input
  - `cd ~/NixConfig && nix flake check` - Validate the flake
  - `cd ~/NixConfig && nix why-depends .#nixosConfigurations.$(hostname).config.system.build.toplevel 'nixpkgs#<pkg>'` - Check dependency chain
  - `nix-locate --whole-name bin/<name>` (default `neovim`) - Find which package provides a binary (nix-index)
- **Git & GitHub**:
  - `gh pr create --fill --base <base>` (default `main`) - Open PR with auto-filled description
  - `gh pr checkout <number>` (default `1`) - Check out a pull request
  - `git blame -L <start>,<end> <file>` - Locate line origin
  - `git commit --fixup=<target> && git rebase -i --autosquash <base>` - Fixup + autosquash
- **Jujutsu (`jj`)**:
  - `jj new 'trunk()'` - Start work on top of trunk
  - `jj describe -m '<message>'` - Describe the current change
  - `jj undo` - Undo the last operation
- **Tmux**:
  - `tmux attach -t $(tmux list-sessions -F '#{session_name}' | fzf)` - Fuzzy session attach
  - `sesh picker` - Sesh session picker
  - `tmux capture-pane -t <pane> -p -S -<lines> > <output>` - Capture pane scrollback
- **Files & System**:
  - `rg -n --hidden --glob '!.git' '<query>' <path>` - Search codebase
  - `rg --files | fzf | xargs -r nvim` - Fuzzy-open a file in Neovim
  - `yazi <dir>` - Open Yazi in a directory
  - `zip -r <output> <target>` / `unzip <archive> -d <dest>` - Create and extract zip archives (plus `unzip -l` to list and single-member extraction)
  - `python3 -m http.server <port> --bind 127.0.0.1 -d <dir>` - Local file server
  - `mmsg get all-clients | jq` - Inspect MangoWC Wayland clients
- **On-demand tools**:
  - `nix shell nixpkgs#<package> -c <command> <args>` - Grab a package and run it with arguments; `<command>` defaults to the package name (e.g. `nix shell nixpkgs#dust -c dust ./`)
  - `nix run nixpkgs#<package> -- <args>` - Run a package's default command without installing it

---

## Fish Shell & Starship Prompt

Configured in `modules/features/shell/shell.nix`:

### Cached FZF File Traversal (`__fzf_cache_fd`)

Standard `fzf` file and directory traversal searches the entire directory tree with `fd` on every invocation (`Ctrl + T`, `Alt + C`). In large workspaces like the Linux kernel or complex monorepos, this causes noticeable latency.

NixConfig implements a custom caching function `__fzf_cache_fd`:
- Calculates a SHA-256 hash of the current working directory path.
- Stores the output of `fd --strip-cwd-prefix --hidden --exclude .git` in `$XDG_RUNTIME_DIR/fzf_fd_cache/<hash>` using atomic temporary-file replacement.
- Reuses the cached file list for up to **5 minutes** (300 seconds), making subsequent fuzzy file lookups instantaneous while keeping cached data isolated in user RAM.

### Zoxide Directory Picker (`Alt + Z`)

`zoxide` provides two fish commands via `programs.zoxide.enableFishIntegration`:

- **`z <query>`**: Direct frecency jump (no UI).
- **`zi`**: Interactive picker — `zoxide query --interactive` pipes zoxide's ranked directory history into `fzf`, then `cd`s to the selection. Because it drives `fzf` directly, it inherits the themed `FZF_DEFAULT_OPTS` (rounded border, eza long-view preview for directories). Pass a query to pre-filter, e.g. `zi nix`.
- **`Alt + Z`**: Keybinding that runs `zi` from the command line without typing it (bound in both default and insert modes), mirroring the existing `Ctrl + P` cheatsheet picker.

### Custom Functions & Aliases

- **`nixconf`**: Changes directory to `~/NixConfig` and prints recent Jujutsu commits (`jj log --limit 5`).
- **`nixup`**: Pulls upstream Git commits and runs `nh os switch`.
- **`mkcd <dir>`**: Creates directory and enters it in one command.
- **`man <tool>`**: Shows the tldr page, falling back to the real man page when tldr has nothing for it.
- **`ping <host>`**: Graphs latency with gping. Invocations using ping's own flags (`-c`, `-W`, `-i`, `-n`, and similar) are handed to the real ping instead.
- **`y`**: Function that browses with yazi, then `cd`s into the last directory.
- **`nixclean`**: Abbreviation for `sudo nix-collect-garbage --delete-older-than 30d`.
- **`j` / `jl` / `jd` / `js` / `jc` / `jn` / `jp` / `jf`**: Full suite of Jujutsu VCS shortcuts (see [Jujutsu Guide](jujutsu.md)).

### Atuin History Sync

`modules/features/shell/atuin.nix` installs Atuin and hooks it into Fish with `atuin init fish --disable-ai | source`. History syncs to `https://atuin.ssnibles.xyz`; the address is set in `~/.config/atuin/config.toml`, while the sync key and session stay in `~/.local/share/atuin` because they are per-machine secrets. The AI binding is disabled because no provider is configured and its `?` binding would intercept a bare question mark at an empty prompt.

Up-arrow and `Ctrl + R` open Atuin's history search. Fish sources package snippets before the system config, so Atuin loads after fzf-fish and overrides fzf's `Ctrl + R` history search; `Ctrl + T` and `Alt + C` still use fzf.

Enrolment, the server-side `openRegistration` toggle, and the login flow are documented in the [Networking Guide](networking-sync.md#atuin-history-sync).

### Starship Prompt

- **Transient Prompt**: Reduces previous commands to a minimal `>> ` prompt to preserve terminal vertical space.
- **Character**: Green `╰──>>` on success, red `╰──>>` on error.
- **Context Indicators**:
  - Active Git branch, commit status (ahead, behind, modified, staged, stashed).
  - Runtime indicators for Node.js, Rust, Python when relevant files are detected.
  - Nix shell indicator (`[nix-shell]`).
  - Command execution duration indicator when commands take longer than 2 seconds.
  - Laptop battery indicator with warnings when discharging below 20%.
