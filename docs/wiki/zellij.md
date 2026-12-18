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
| `zellij.nix` | Builds the wasm plugins, renders the templates, writes the hjem files, merges the permission cache, defines `za` and the `zj*` aliases. |
| `zellij/_render.nix` | Fills `@name@` placeholders in the KDL templates. |
| `zellij/config.kdl` | Options, plugin configuration, `keybinds preset="nixos"`, theme name and layout name. |
| `zellij/keybinds.kdl` | The whole keymap, as a Zellij keybind preset. |
| `zellij/theme.kdl` | The `nixos` theme, one style block per UI element. |
| `zellij/layout.kdl` | Tab template with the bar, plus the tiled and floating swap layouts. |
| `zellij-plugin/src/lib.rs` | Shared plugin helpers: palette parsing, ANSI styling, grapheme-aware fitting, fuzzy matching. |
| `zellij-plugin/src/main.rs` | `zjbar`, the status bar. |
| `zellij-plugin/src/bin/zjcmd.rs` | `zjcmd`, the command palette. |

The KDL files are plain KDL with `@token@` placeholders, rendered in Nix. They
can be read, diffed and checked by Zellij itself without untangling Nix string
escapes. `_render.nix` starts with an underscore so the import-tree module
loader skips it, as it does with every other `_`-prefixed file.

## How the pieces connect

- `zellij.nix` builds both plugins for `wasm32-wasip1`, links them into
  `~/.local/share/zellij/plugins/` through Hjem, and hands those stable paths
  to `_render.nix`, which substitutes them into `config.kdl`.
- `config.kdl` defines the plugin aliases `zjbar` and `zjcmd`, so the layout can
  refer to `zjbar` by name.
- The keymap lives in a preset file. Zellij looks for presets in
  `~/.config/zellij/keybinds` by default, so `config.kdl` only has to say
  `keybinds preset="nixos"`. The same preset is listed in the settings screen
  and can be printed with `zellij setup --dump-keybinds nixos`.
- Plugin permissions are keyed by the absolute `.wasm` path. Activation
  merges `zjbar` and `zjcmd` entries into `~/.cache/zellij/permissions.kdl`
  with every permission granted, keeping existing entries so rebuilds and
  resurrected sessions never prompt. Paths found in saved session layouts are
  merged too, because an old session still asks for the plugin path it was
  created with.
- Plugin binaries sit behind symlinks in `~/.local/share/zellij/plugins/`, and
  `config.kdl` references those stable paths. Saved session layouts therefore
  keep working after a rebuild or garbage collection instead of pointing at an
  old store path. Plugin config uses command names (`zellij`, `yazi`, `fish`,
  `setsid`) so saved layouts do not bake in old binaries either.
- Session resurrection is Zellij's built-in serializer. It saves every 5
  seconds, and restores each pane's last 1000 lines as well as the layout and
  cwd. `za`, `leader S` and `leader w` all go through the built-in restoration
  and session manager.
- `default_mode "locked"` lives in the preset header, next to the keymap that
  depends on it, rather than in `config.kdl`.

## Look and feel

- **One bar row.** The tab template puts a borderless, single-row `zjbar` pane
  above the panes. `pane_frame_style "none"` removes pane frames, so panes touch
  and no title row eats space.
- **Bar layout.**
  `[leader] [session] [1 · nvim] [2 · fish] ... [~/path]`
  - The leader pill appears only while the leader mode is active: yellow
    background, bar-coloured text.
  - The session pill is accent text on the bar background.
  - The focused tab is accent text on `bgSubtle` with wider margins; other tabs
    are `fgMid` on the bar background, so they draw no block.
  - Tab labels are lowercased and run `number · program`, where the program is
    the foreground command in the tab's focused pane (`get_pane_running_command`).
    Zellij's auto names (`Tab #3`) are hidden. A rename (`leader ,`) replaces
    the program name with the stored name.
  - Numbers come from each tab's position, so moving a tab renumbers it.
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
and the 0.46 right-click context menu all keep working. Those bindings are not
in the table below, because they come from Zellij and not from `keybinds.kdl`.

### Every keybind

`keybinds.kdl` is the whole keymap, so this table has one row per `bind`
statement in file order within each mode. Keys on the same row do the same thing.
The KDL block names are `locked`, `tmux` (leader), `scroll`, `search`,
`entersearch`, `renametab`, `renamepane` and `prompt`.

| Mode | Keys | Action |
| :--- | :--- | :--- |
| Locked | `` ` `` | Enter leader mode |
| Leader | `` ` `` | Write one literal backtick, for a tmux session nested in a pane |
| Leader | `Esc`, `Ctrl c` | Back to locked |
| Leader | `v`, `\|`, `\` | Split right |
| Leader | `s`, `-`, `_` | Split down |
| Leader | `h`, `Left` | Focus the pane to the left |
| Leader | `j`, `Down` | Focus the pane below |
| Leader | `k`, `Up` | Focus the pane above |
| Leader | `l`, `Right` | Focus the pane to the right |
| Leader | `q` | Focus the next pane |
| Leader | `;` | Focus the last focused pane |
| Leader | `H` | Resize the pane left, repeating until `Esc` |
| Leader | `L` | Resize the pane right, repeating until `Esc` |
| Leader | `J` | Resize the pane down, repeating until `Esc` |
| Leader | `K` | Resize the pane up, repeating until `Esc` |
| Leader | `x` | Close the focused pane |
| Leader | `z` | Toggle fullscreen for the focused pane |
| Leader | `b` | Toggle pane frames |
| Leader | `f` | Toggle floating panes |
| Leader | `E` | Embed the pane in the tiling, or float it |
| Leader | `B` | Break the pane into a new tab |
| Leader | `y` | Sync input to every pane in the tab |
| Leader | `m` | Toggle mouse mode |
| Leader | `=` | Next swap layout |
| Leader | `{` | Move the pane left |
| Leader | `}` | Move the pane right |
| Leader | `Ctrl k` | Clear the focused pane |
| Leader | `e` | Floating yazi at the focused pane's cwd |
| Leader | `c`, `n` | New tab in the focused pane's cwd |
| Leader | `Q` | Close the tab |
| Leader | `[` | Previous tab |
| Leader | `]` | Next tab |
| Leader | `Tab` | Toggle between the current and the last tab |
| Leader | `1` | Go to tab 1 |
| Leader | `2` | Go to tab 2 |
| Leader | `3` | Go to tab 3 |
| Leader | `4` | Go to tab 4 |
| Leader | `5` | Go to tab 5 |
| Leader | `6` | Go to tab 6 |
| Leader | `7` | Go to tab 7 |
| Leader | `8` | Go to tab 8 |
| Leader | `9` | Go to tab 9 |
| Leader | `<` | Move the tab left, renumbering it |
| Leader | `>` | Move the tab right, renumbering it |
| Leader | `,` | Rename the tab |
| Leader | `:` | Command palette (`zjcmd`) |
| Leader | `S`, `w` | Session manager (built-in, includes resurrection) |
| Leader | `V` | Scroll and copy mode |
| Leader | `/`, `?` | Search |
| Leader | `d` | Detach from the session |
| Leader | `X` | Quit Zellij |
| Scroll | `Esc`, `Ctrl c`, `Ctrl s`, `q` | Back to the bottom, locked |
| Scroll | `j`, `Down` | Scroll down one line |
| Scroll | `k`, `Up` | Scroll up one line |
| Scroll | `g` | Scroll to the top |
| Scroll | `G` | Scroll to the bottom |
| Scroll | `d` | Half page down |
| Scroll | `u` | Half page up |
| Scroll | `Ctrl f`, `PageDown`, `Right`, `l` | Page down |
| Scroll | `Ctrl b`, `PageUp`, `Left`, `h` | Page up |
| Scroll | `/`, `?` | Enter search |
| Scroll | `n` | Next match |
| Scroll | `N` | Previous match |
| Scroll | `y` | Copy the mouse selection |
| Scroll | `[` | Previous shell prompt |
| Scroll | `]` | Next shell prompt |
| Scroll | `m` | Select the command at the cursor |
| Scroll | `c` | Copy the last command's output |
| Search | `Esc`, `Ctrl c`, `Ctrl s`, `q` | Back to the bottom, locked |
| Search | `j`, `Down` | Scroll down one line |
| Search | `k`, `Up` | Scroll up one line |
| Search | `n` | Next match |
| Search | `N`, `p` | Previous match |
| Search | `/`, `?` | Edit the query |
| Search | `c` | Toggle case sensitivity |
| Search | `w` | Toggle wrap |
| Search | `o` | Toggle whole word |
| Search, typing | `Ctrl c`, `Esc` | Back to scroll mode without searching |
| Search, typing | `Enter` | Run the search |
| Rename tab | `Ctrl c`, `Esc` | Restore the old name, back to locked |
| Rename tab | `Enter` | Accept the name, back to locked |
| Rename pane | `Ctrl c`, `Esc` | Restore the old name, back to locked |
| Rename pane | `Enter` | Accept the name, back to locked |
| Prompt | `y`, `Enter` | Confirm |
| Prompt | `n`, `Esc` | Deny |

`V` opens scroll mode and `/` opens search, so those keys sit one level deeper
than the leader. Rename and rename pane collect typing until `Enter`, `Esc` or
`Ctrl c`; the prompt bindings exist so a dialogue can never trap the user.

Zellij cannot select text from the keyboard (there is no selection action), so
`v`, `V` and `Ctrl v` cannot be bound. Text is selected with the mouse and
copied by `copy_on_select`; `y` re-copies the active selection.

## Bar behaviour

`zjbar` is a one-row plugin pane in the tab template. It:

- reads the focused pane's cwd through the plugin API, so it follows pane focus
  and updates live;
- caches the stored tab names and only calls `get_tab_info` when the displayed
  name changes, because that call is a blocking host round trip;
- labels each tab with the program in its focused pane, read through
  `get_pane_running_command`. A pane or title change triggers a re-read, and a
  one second poll re-reads every tab. The poll is needed because a shell
  retitles the pane before it execs the command, so the first answer is the
  wrapper script's interpreter: Nix-wrapped `nvim` reports `bash` for a moment,
  and nothing later changes that title to correct it;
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
before running anything. Session switching and resurrection are left to the
built-in session manager (`leader S` or `leader w`), which lists running and
resurrectable sessions and handles both. Session mutation (rename, kill, delete)
goes through a separate `zellij` process rather than the plugin API, because
those API calls run on the plugin's own thread and wait for the screen, which
can freeze the UI.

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
program labels, and the right-aligned cwd, so it stays.
