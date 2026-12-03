# Zellij Workspace Multiplexer

Zellij is the alternative workspace multiplexer to tmux. It runs locked, with a
backtick leader, one bar row above every tab, and a colour palette generated
from `config.theme.colours`.

- Module: `modules/features/shell/zellij.nix`
- Templates: `modules/features/shell/zellij/`
- Plugins: `modules/features/shell/zellij-plugin/`

## Files

| Path (inside `modules/features/shell/`) | Purpose |
| :--- | :--- |
| `zellij.nix` | Builds the wasm plugins, renders the templates, writes the hjem files, defines `za` and the `zj*` aliases. |
| `zellij/_render.nix` | Fills `@name@` placeholders in the KDL templates. |
| `zellij/config.kdl` | Options, plugin configuration, `keybinds preset="nixos"`, theme name and layout name. |
| `zellij/keybinds.kdl` | The whole keymap, as a Zellij keybind preset. |
| `zellij/theme.kdl` | The `nixos` theme, one style block per UI element. |
| `zellij/layout.kdl` | Tab template with the bar, plus the tiled and floating swap layouts. |
| `zellij-plugin/src/lib.rs` | Shared plugin helpers: palette parsing, ANSI styling, grapheme-aware fitting, fuzzy matching. |
| `zellij-plugin/src/main.rs` | `zjbar`, the status bar. |
| `zellij-plugin/src/bin/zjcmd.rs` | `zjcmd`, the command and session palette. |

The KDL files are plain KDL with `@token@` placeholders, rendered in Nix. They
can be read, diffed and checked by Zellij itself without untangling Nix string
escapes. `_render.nix` starts with an underscore so the import-tree module
loader skips it, as it does with every other `_`-prefixed file.

## How the pieces connect

- `zellij.nix` builds both plugins for `wasm32-wasip1`, then hands their store
  paths to `_render.nix`, which substitutes them into `config.kdl`.
- `config.kdl` defines the plugin aliases `zjbar` and `zjcmd`, so the layout can
  refer to `zjbar` by name.
- The keymap lives in a preset file. Zellij looks for presets in
  `~/.config/zellij/keybinds` by default, so `config.kdl` only has to say
  `keybinds preset="nixos"`. The same preset is listed in the settings screen
  and can be printed with `zellij setup --dump-keybinds nixos`.
- Plugin permissions are keyed by the absolute `.wasm` path. The module writes
  `~/.cache/zellij/permissions.kdl` with the same store paths, so a rebuild
  grants them without a prompt. The file is copied, not symlinked, because
  Zellij rewrites it when permissions change.
- `default_mode "locked"` lives in the preset header, next to the keymap that
  depends on it, rather than in `config.kdl`.

## Look and feel

- **One bar row.** The tab template puts a borderless, single-row `zjbar` pane
  above the panes. `pane_frame_style "none"` removes pane frames, so panes touch
  and no title row eats space.
- **Bar layout.**
  `[leader] [session] [1 tab] [2 tab] ... [~/path]`
  - The leader pill appears only while the leader mode is active: yellow
    background, bar-coloured text.
  - The session pill is accent text on the bar background.
  - The focused tab is accent text on `bgSubtle` with wider margins; other tabs
    are `fgMid` on the bar background, so they draw no block.
  - Tab names are lowercased. Zellij's auto names (`Tab #3`) are hidden, leaving
    the number only.
  - The focused pane's working directory is right-aligned in teal, with `~` for
    the home directory and the head of long paths replaced by `...`.
  - Segments that do not fit are dropped from the right and an ellipsis is
    added, so the cwd never gets pushed off the bar.
- **Flat status blocks.** `simplified_ui true` keeps the built-in plugins free
  of the arrow font. `zjbar` draws its own blocks and does not depend on it.
- **Theme.** `theme.kdl` maps the palette onto Zellij's style slots:

| Slot | Base | Background | Emphases |
| :--- | :--- | :--- | :--- |
| `text_unselected` | `fg` | `bg` | yellow, teal, green, purple |
| `text_selected` | `fg` | `bgSubtle` | yellow, teal, green, purple |
| `ribbon_selected` | `accent` | `bgSubtle` | red, orange, purple, teal |
| `ribbon_unselected` | `fgMid` | `bg` | red, orange, purple, teal |
| `table_title` | `accent` | `bg` | yellow, teal, green, purple |
| `table_cell_*`, `list_*` | `fg` | `bg` / `bgSubtle` | yellow, teal, green, purple |
| `frame_selected` | `accent` | `bg` | yellow, teal, green, purple |
| `frame_highlight` | `yellow` | `bg` | purple, then yellow |
| `exit_code_success` | `green` | `bg` | teal, `bg`, purple, teal |
| `exit_code_error` | `red` | `bg` | yellow, then `bg` |

The multiplayer player colours run through purple, teal, accent, yellow, green,
orange, red, `fgMid`, `fgDim` and `fg` in that order.

## Keymap

Locked is the base mode. Unbound keys go straight to the program. The leader is
`` ` ``, and every one-shot action returns to locked by itself. Resize and the
scroll and search modes stay open so they can repeat.

The preset defines keys only. A preset without a `mousebinds` block inherits
Zellij's default mouse bindings, so click, drag, wheel scroll, copy on select
and the 0.46 right-click context menu all keep working.

### Leader (`` ` ``)

| Keys | Action |
| :--- | :--- |
| `` ` `` | Write a literal backtick, for a tmux session nested in a pane |
| `Esc`, `Ctrl c` | Back to locked |
| `v`, `\|`, `\` | Split right |
| `s`, `-`, `_` | Split down |
| `h` `j` `k` `l`, arrows | Focus pane |
| `q` | Next pane |
| `;` | Last pane |
| `H` `J` `K` `L` | Resize, repeating until `Esc` |
| `x` | Close pane |
| `z` | Fullscreen |
| `b` | Toggle pane frames |
| `f` | Toggle floating panes |
| `E` | Embed or float the pane |
| `B` | Break pane into a new tab |
| `y` | Sync input to all panes in the tab |
| `m` | Toggle mouse mode |
| `=` | Next swap layout |
| `{`, `}` | Move pane left or right |
| `Ctrl k` | Clear the pane |
| `e` | Floating yazi at the focused pane's cwd |
| `c`, `n` | New tab in the focused pane's cwd |
| `Q` | Close tab |
| `[`, `]` | Previous or next tab |
| `Tab` | Toggle between the last two tabs |
| `1` to `9` | Go to tab |
| `<`, `>` | Move tab left or right |
| `,` | Rename tab |
| `:` | Command palette (`zjcmd`) |
| `S` | Session picker (`zjcmd`) |
| `V` | Scroll and copy mode |
| `/`, `?` | Search |
| `d` | Detach |
| `X` | Quit |
| `w` | Session manager |

### Scroll and copy (leader + `V`)

| Keys | Action |
| :--- | :--- |
| `Esc`, `Ctrl c`, `Ctrl s`, `q` | Back to the bottom, locked |
| `j` `k`, arrows | Scroll a line |
| `g`, `G` | Top, bottom |
| `d`, `u` | Half page down, up |
| `Ctrl f`, `PageDown`, `Right`, `l` | Page down |
| `Ctrl b`, `PageUp`, `Left`, `h` | Page up |
| `/`, `?` | Enter search |
| `n`, `N` | Next, previous match |
| `y` | Copy the mouse selection |
| `[`, `]` | Previous, next shell prompt |
| `m` | Select the command at the cursor |
| `c` | Copy the last command's output |

Zellij cannot select text from the keyboard (there is no selection action), so
`v`, `V` and `Ctrl v` cannot be bound. Text is selected with the mouse and
copied by `copy_on_select`; `y` re-copies the active selection.

### Search (leader + `/`)

| Keys | Action |
| :--- | :--- |
| `Esc`, `Ctrl c`, `Ctrl s`, `q` | Back to the bottom, locked |
| `j` `k`, arrows | Scroll a line |
| `n` | Next match |
| `N`, `p` | Previous match |
| `/`, `?` | Edit the query |
| `c`, `w`, `o` | Toggle case sensitivity, wrap, whole word |

### Prompts

- Rename tab and rename pane: `Enter` accepts, `Esc` or `Ctrl c` restores the
  old name.
- Confirmation dialogues: `y` or `Enter` confirms, `n` or `Esc` denies. The
  prompt bindings exist so a dialogue can never trap the user.

## Bar behaviour

`zjbar` is a one-row plugin pane in the tab template. It:

- reads the focused pane's cwd through the plugin API, so it follows pane focus
  and updates live;
- caches the stored tab names and only calls `get_tab_info` when the displayed
  name changes, because that call is a blocking host round trip;
- only acts on a control message in the tab that holds the focused pane, so a
  pipe that reaches every tab still opens one tab or one popup;
- starts `leader c` tabs through `zellij action new-tab --cwd`, because `NewTab`
  cannot inherit a directory;
- toggles a floating yazi at the focused cwd, reusing an existing yazi pane in
  the same tab when there is one.

Keys do not drive the bar directly; the keymap sends it `new-tab` and
`toggle-yazi` messages with `MessagePlugin`.

## Command palette

`leader :` launches `zjcmd` as a floating pane. It lists Zellij actions with a
fuzzy filter, prompts for arguments where a command needs one, and closes itself
before running anything.

`leader S` opens the same plugin straight into its session picker, which lists
live and resurrectable sessions. Session mutation (rename, kill, delete) goes
through a separate `zellij` process rather than the plugin API, because those
API calls run on the plugin's own thread and wait for the screen, which can
freeze the UI.

## Checks

```sh
# Config, keymap and layout parse. Run after a rebuild, when the files are in
# their real location.
zellij setup --check

# Render the templates without building the system. Pass a palette and the
# plugin paths, as the module does.
nix-instantiate --eval --strict --json --expr \
  'import ./modules/features/shell/zellij/_render.nix { ... }'

# Plugins: formatting, then a wasm32-wasip1 build through the system build.
cd modules/features/shell/zellij-plugin && cargo fmt --check
nix build .#nixosConfigurations.desktop.config.system.build.toplevel
```

A live check needs a real terminal. Run Zellij with `--config-dir` pointing at
a directory holding the rendered files, then confirm the bar, the leader keys,
the scroll mode and the palette.

## Why the custom bar stays

Zellij 0.46 ships `zellij:bars` with `tab-bar`, `status-bar`, `compact-bar`,
`link` and `mode-hints` roles. Swapping `zjbar` for the compact bar was tested.
It renders as `Zellij (session) LOCKED  work  [ 4 running v ]`: it shows the
mode name and only the focused tab, and it has no working-directory segment.
The custom bar keeps the session pill, the full tab list with tab numbers and
the right-aligned cwd, so it stays.
