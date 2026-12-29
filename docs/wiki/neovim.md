# Declarative Neovim

Neovim is built from the nightly overlay and configured by a Lua tree that is
symlinked into the home directory. Nix owns packages; Lua owns behaviour.

## Ownership

| Layer | Owner | Rebuild needed |
| :--- | :--- | :--- |
| Package, plugins, treesitter grammars, LSPs, formatters, linters, debug adapters | `modules/features/apps/neovim.nix` | yes |
| Options, keymaps, autocommands, LSP settings, theme | `modules/features/nvim-src/` | no |

`nvim-src/` is linked to `~/.config/nvim` for the user and root, so editing Lua
is live. There is no runtime plugin manager: everything is on the packpath at
startup.

## Wrapper

`neovim.nix` wraps the nightly package with `pkgs.wrapNeovimUnstable`:

- `wrapRc = false`, so `VIMINIT` is unset and `~/.config/nvim/init.lua` loads
  like any normal install.
- `plugins` are injected through the packpath. They are the same list that was
  on the runtimepath before.
- `wrapperArgs` puts the Neovim-specific servers, formatters and adapters on
  `PATH` (ahead of the system) and exports `NVIM_JAVA_BUNDLES` for nvim-jdtls.
  Language toolchains come from the project's development shell.
- `viAlias` and `vimAlias` create `vi` and `vim`, and `EDITOR` is set to `nvim`.

## Layout

All line counts include comments. Files marked "data" are carried over.

```
modules/features/nvim-src/                7571 lines
├── init.lua                               31   leader, loader, ui2, requires
├── lsp/                                   one file per server, 18 total
│   ├── clangd.lua                         43   Nix C flags via before_init
│   ├── nixd.lua                           85   flake root and host detection
│   └── <server>.lua                            declarative tables
├── snippets/                              data: java 18, nix 91, typst 979
└── lua/
    ├── options.lua                        128  all vim.opt and Neovide globals
    ├── filetypes.lua                      74   filetype mappings and the pane table
    ├── commands.lua                       27   :Mes and :StartupTime
    ├── autocmds.lua                       157  filetype policy, one augroup per feature
    ├── util.lua                           70   toggles, capabilities, C flags
    ├── external.lua                       48   optional binaries, the only place they are named
    ├── terminal.lua                       90   reused shell buffer
    ├── diagnostics.lua                   263   vim.diagnostic and inline text
    ├── diagnostics/
    │   ├── render.lua                    336   inline layout and extmarks
    │   ├── related.lua                   54    related LSP diagnostics
    │   └── styles.lua                    120   styles, highlights and saved choice
    ├── vcs.lua                            107  gitsigns, grug-far, jjui
    ├── project.lua                        60   automatic project root cwd
    ├── session.lua                        26   mini.sessions setup and save
    ├── theme/
    │   ├── init.lua                       102  palette, mini.base16, fold text
    │   └── highlights.lua                 328  data
    ├── ui/
    │   ├── init.lua                       19
    │   ├── notify.lua                     391  notification and progress provider
    │   ├── notify/
    │   │   ├── card.lua                   128  card rendering and highlights
    │   │   ├── history.lua                73   history storage and :Notifications
    │   │   └── progress.lua               245  LSP progress floats and spinner
    │   ├── text.lua                       149  shared text measuring and wrapping
    │   ├── statusline/
    │   │   ├── init.lua                   87   assembly, width budget and separators
    │   │   ├── mode.lua                   82   mode, selection, macro
    │   │   ├── context.lua                116  search, git, diagnostics
    │   │   ├── info.lua                   49   dap, format, filetype, position
    │   │   ├── filename.lua               81   headers and path truncation
    │   │   ├── icons.lua                  42   glyphs and highlighted file icons
    │   │   └── util.lua                   21   statusline string helpers
    │   ├── tabline.lua                    17   optional buffer tabs (disabled)
    │   ├── starter.lua                    28   optional start screen (disabled)
    │   ├── cmdline.lua                    28   ui2 command bar
    │   ├── msg.lua                        103  message routing and pager frames
    │   ├── float.lua                      30   centred float for terminal programs
    │   ├── leap.lua                       43
    │   ├── splits.lua                     7
    │   ├── dial.lua                       19
    │   ├── render.lua                     19   markview, indent guides, autotag
    │   └── no_neck_pain.lua               23   centred side pads
    ├── edit/
    │   ├── init.lua                       9
    │   ├── treesitter.lua                 24   textobjects and context
    │   ├── enter.lua                      116  list and comment continuation
    │   ├── todo.lua                       34   TODO highlighting, jumps and picker
    │   ├── mini.lua                       92   mini modules and mini.clue
    │   ├── replace.lua                    35   buffer find and replace
    │   ├── yank.lua                       6    yanky.nvim
    │   └── guess_indent.lua               3    guess-indent.nvim
    ├── completion/
    │   ├── init.lua                       5
    │   ├── snippets.lua                   24
    │   ├── blink.lua                      123
    │   ├── sources.lua                    58
    │   └── copilot.lua                    53
    ├── lsp/
    │   ├── init.lua                       108  registration and :LspHealth pane
    │   ├── attach.lua                     132  attach maps and highlights
    │   └── ui.lua                         17   aerial, goto-preview
    ├── tools/
    │   ├── init.lua                       6
    │   ├── format.lua                     76   conform and autoformat toggles
    │   ├── lint.lua                       54   nvim-lint
    │   ├── neogen.lua                     3    annotation generator
    │   └── neotest.lua                    53   test runners and adapters
    ├── keymaps/                           global maps only, grouped by domain
    │   ├── init.lua                       11
    │   ├── groups.lua                     20   leader labels for mini.clue
    │   ├── editor.lua                     84   edits, yanks, sessions
    │   ├── motion.lua                     56
    │   ├── windows.lua                    73
    │   ├── code.lua                       91   diagnostics, TODO, LSP, format, neogen
    │   ├── find.lua                       46   pickers, TODO search, yank history
    │   ├── debug.lua                      48
    │   ├── test.lua                       37   neotest keys
    │   ├── rest.lua                       6    kulala scratchpad
    │   └── lang.lua                       36
    ├── nav/
    │   ├── init.lua                       6
    │   ├── picker.lua                     87   fzf-lua and vim.ui.select
    │   ├── files.lua                      78   oil and image paste
    │   ├── tree.lua                       40   neo-tree sidebar
    │   └── rename.lua                     70   :SmartRename
    ├── debugger/
    │   ├── init.lua                       12   dap-view
    │   └── adapters.lua                   129  Python, Go, LLDB, JS
    └── lang/
        ├── init.lua                       8
        ├── rust.lua                       38
        ├── c.lua                          57
        ├── typst.lua                      46
        ├── java.lua                       93
        ├── http.lua                       21   kulala HTTP files
        └── godot.lua                      49   external editor pipe and LSP retry
```

`init.lua` sets the leader, enables the Lua loader and ui2, then requires the
modules in this order: options, filetypes, commands, project, session, theme,
ui, edit, completion, lsp, diagnostics, tools, nav, vcs, debugger, lang,
terminal, autocmds, keymaps. Modules require their own dependencies where they are used,
so the order is not load-bearing.

## Live edit property

The Lua tree is symlinked, so options, keymaps, autocommands, theme, LSP server
tables and snippets change on the next start with no rebuild. Adding or removing
a plugin or tool needs a rebuild because it is a Nix change. The palette file is
generated by Nix at `~/.local/share/nvim/nvim-palette.lua`; a `theme.active`
change reaches Neovim on the next rebuild, and root keeps the built-in vague
fallback.

## Theme and palette

`theme/init.lua` loads the generated palette when present and maps the Nix
theme tokens to the Neovim names (`accent` to blue, `teal` to cyan, `fgDim` to
comment). Selection, search and magenta are blended from those tokens. Without
the generated file the original vague palette is used, so the Lua tree still
works for root or a bare checkout.

## Language servers

Server definitions are plain tables in `lsp/<server>.lua`, which `vim.lsp.config`
resolves by name. The managed server list is derived from those files, so adding
a server means adding one file and nothing else. A server is enabled only when
its executable exists, or when it defines a command function; `gdscript.lua`
uses that to probe Godot's editor language server on port 6005 before attaching.
`:LspHealth` opens a scratch pane listing every managed server and whether it
was found, plus the clients attached to the current buffer. Running it again
reuses and refreshes that pane.

`clangd.lua` injects the include flags from the current `nix develop` shell in
`before_init`. `nixd.lua` detects the flake root and host at runtime, falling
back to the flake that contains the live-linked config tree. `lua_ls.lua` adds
every plugin Lua directory from the packpath to its workspace library, so
`mini.*`, `fzf-lua` and the other installed plugins resolve while editing the
config.

LSP attach enables reference highlighting on `CursorHold` and clears it on
cursor move, using the `LspReference*` groups in the palette. When a client
Sticky code context comes from `nvim-treesitter-context`, configured in
`edit/treesitter.lua`.

Specialised wrappers still live in Nix: `qmlls` gets the QtQuick and Quickshell
import paths, and `zls` gets the Wayland, wlroots and pixman header paths.

## Keymaps

All global maps live under `lua/keymaps/`, one file per domain, and every map
has a `desc`. Buffer-local maps live with the feature that owns the buffer:
LSP attach, gitsigns, aerial, clangd, java, typst, HTTP files, yanky and the
session prompts. They pass `buf = ` in the keymap options, which replaces
`buffer = ` (deprecated in 0.12). mini.clue (which-key) is enabled: leader
groups are defined in `keymaps/groups.lua` and used by the menu, so the menu and
the maps cannot drift apart.

The groups are `a` copilot, `b` buffers, `c` code, `d` diagnostics, `f` find,
`g` git, `l` lsp, `m` dap, `q` quit/session/lists, `r` refactor/rust, `R` rest,
`t` toggles/terminal, `T` tabs, `u` tests, `v` select and `w` window.

## Statusline

`ui/statusline/` renders a zline-style statusline with the native 'statusline'
expression:

- Left: mode badge, visual selection size, macro register, search count, git
  branch with coloured diff counters, and error and warning counts, with a
  subtle `│` rule between context segments.
- Right: DAP status, format and encoding warnings, filetype and position. The
  position segment shows `line:column/total`, with the total dimmed.
- The filename segment handles quickfix, help, terminal, oil, man and grug-far
  headers, and truncates long paths from the left so the tail stays visible.
- Inactive windows get a dimmed file icon, path and `line:column/total`.
- File icons come from mini.icons on the filename; the filetype segment shows
  the label only. Spell and the LSP client count are off, matching the previous
  zline configuration.
- `showcmd` is off, so pending keys such as operators and counts never appear
  in the statusline. mini.clue still shows the key menu after a prefix.
- The status column is `%l` between the sign column and a `▏` rule, so it
  follows 'number' and 'relativenumber' and shows no number where both are off
  (help, pad windows).

`ui/statusline/init.lua` measures the left and right segments, gives the
filename the remaining width with a margin, and leaves the command line alone.
A segment returns its own text, highlight switches and internal padding,
starting with one space; the assembly resets to `StlBar` after each one so a
coloured segment cannot leak into the next.

## Disabled UI additions

`ui/tabline.lua` (buffer tabs over mini.tabline) and `ui/starter.lua` (a start
screen with recent files) are kept in the tree but commented out in
`ui/init.lua`. Their palette highlight groups remain in `theme/highlights.lua`,
so uncommenting the two requires in `ui/init.lua` enables them again.

## Command line

`cmdheight=0` plus ui2 gives a full-width command bar above the statusline.
`ui/cmdline.lua` styles the `cmd` window with `StlCmdText`, clears the search
highlights the way ui2 does, and raises `cmdwinheight` to 15 for `q:`.

The typed command text stays in that bar, not in the statusline. While a `/` or
`?` pattern is typed, the statusline search segment shows the live count and
`FWD` or `BWD`, or `NO MATCH`. The typed pattern is counted without replacing
the last committed search pattern.

`ui/msg.lua` frames the message window with a full border and gives the pager
and dialog the `msgsep` rule on top, since those fill the screen and have no
room for the other edges.

## Notifications

`ui/notify.lua` replaces `vim.notify` with one framed float per entry in the
statusline palette. Each entry has a coloured level icon and label, the module
that raised it, a rule, and the wrapped message, all on the float background so
the card reads as one block, and the frame takes the level colour too: red for
`ERROR`, yellow for `WARN`, blue for `INFO`, grey for `DEBUG` and `TRACE`, green
for a save or a finished job. The icon and label are coloured with or without a
source, since core messages carry no module name. The source is `opts.title`
when given, otherwise the calling module is read from the call stack
(`tools.format`, `fzf-lua`, and so on). Floats stack upward from the
bottom-right with their borders touching, so there is no blank gap between
them. Up to four entries are shown and older ones are dropped; errors stay for
8 seconds, warnings for 5, info for 3.5, and longer messages add a little more.
`opts.timeout` overrides the time and `false` keeps the card until it is pushed
out. A message that arrives again while its card is up is folded into that card
with a `×N` count and a fresh timer, so a burst does not push the other cards
out, and `opts.hide_from_history` keeps a message out of `:Notifications`. The
floats are `noautocmd`, never take focus, and do not disturb no-neck-pain,
cursorline or the statusline. `:Notifications` opens the 200-entry history in a
split, which is also where the text now lives instead of `:messages`.

Floats are 48 columns wide. The body wraps at that width, caps at 6 lines and
ends with `… N more lines` beyond that; the source line truncates similarly.
Progress cards list at most five tasks and summarise the rest as `… N more`.

LSP progress uses the same floats, one per client: a spinner, the `LSP` label
and the client name in the header, and every running task for that client as a
line in the body, with its percentage when the server sends one. The label
carries the mean percentage of the running tasks that report one, so the
overall position is readable without opening the body. Finished tasks drop out
of the list; when the client goes idle the header becomes a check mark and the
float closes after 1.5 seconds. Fidget is gone, so progress and notifications
share one presenter and one stack.

ui2 has no hook for routing a message, so `ui/msg.lua` wraps its internal
`msg_show` and classifies every kind that `:h ui-messages` lists. Errors
(`emsg`, `echoerr`, `lua_error`, `rpc_error`) and warnings (`wmsg`, `shell_err`)
become notifications, as do the ordinary messages (`echo`, `echomsg`,
`lua_print`, `verbose`, `undo`, `quickfix`, `shell_ret`) and the `:write`
report, which keeps the `SAVE` label. Everything else keeps its ui2 window on
purpose: `"`/`empty` clear the cmdline, `confirm` precedes a prompt, `wildlist`
and `completion` are menu state, `list_cmd` is paged `:ls`/`:set` output,
`search_cmd` is the pattern being typed, `search_count` is drawn in the cmdline,
`shell_cmd`/`shell_out` are the paged `:!cmd` block, and `progress` is replaced
in place during a buffer read or write. A kind that is not listed is unknown, so
it falls through like the empty kind, which is what the API asks clients to do.
The `:messages` history is untouched, and core messages use their label
(`SAVE`, `ERROR`, `WARN`, `INFO`) as the header instead of a source.

## Sessions and project root

`session.lua` wraps `mini.sessions`. Sessions are written before leaving and
the default session is read on startup when Neovim opens with no file. The
keys are `<leader>qs` restore, `<leader>qS` select, `<leader>qW` save and
`<leader>qD` delete. Set `NVIM_STARTUP_TIME=1` to skip session autoread while
profiling.

`project.lua` changes the working directory to the current file's project root
when a file buffer is entered, using markers such as `.git`, `flake.nix`,
`package.json`, `Cargo.toml`, `go.mod` and `pyproject.toml`. `:ProjectRoot`
jumps back to that root after a manual `:cd`. `<leader>cd` still changes to the
file's own directory.

`:StartupTime` runs a headless wrapped Neovim with `--startuptime`, writes the
log to `stdpath("cache")/startuptime.log` and opens it.

## Editing and tools

- `edit/guess_indent.lua` enables `guess-indent.nvim`, so files without an
  editorconfig keep their own indentation instead of the 2-space default.
- `edit/yank.lua` enables `yanky.nvim`. `y`, `p` and `P` use the yank ring,
  `[y`/`]y` cycle it, and `<leader>fy` opens `YankyRingHistory` through the
  existing fzf-lua `vim.ui.select` handler.
- `edit/todo.lua` drives the `mini.hipatterns` TODO groups and `]T`/`[T` jumps.
  `<leader>ft` searches the project for `TODO`, `FIXME`, `NOTE` and `HACK`
  through fzf-lua's grep provider.
- `<leader>cn` runs `neogen` with the existing LuaSnip engine for docstrings
  and annotations.
- `lang/http.lua` maps `.http` and `.rest` files to Kulala. `<leader>Rb` opens
  the scratchpad; in an HTTP buffer `<leader>Rs` sends, `<leader>Ra` sends all,
  `<leader>Rr` replays, `<leader>Rt` toggles headers/body, `<leader>Rc` copies
  as cURL and `<leader>Rq` closes the response.
- `tools/neotest.lua` configures Neotest for Python, Go, Rust, Java and Lua on
  `VimEnter`, after `project.lua` has chosen the project root. The JUnit
  console jar is pinned in Nix under `~/.local/share/nvim/neotest-java`. Test
  toolchains come from each project's development shell, so activate it with
  direnv before running tests. The `<leader>u` group is `ur` nearest, `uf` file, `uA` all,
  `ul` last, `us` summary, `uo`/`uO` output, `uS` stop, `uw` watch and `ud`
  debug.
- `gitsigns` also maps `gA` stage buffer, `gR` reset buffer, `gt` toggle blame,
  `gT` toggle word diff, and `gq`/`gQ` hunks to quickfix.
- `<leader>dq` sends diagnostics to quickfix and `<leader>dW` finds workspace
  diagnostics through fzf-lua. `<leader>dS` cycles the inline diagnostic style
  through `arrow`, `inline` and `minimal`; `:DiagnosticStyle <name>` selects one
  directly and the choice persists in the Neovim state directory. `<leader>dO`
  toggles between overlay continuation lines and virtual lines for wrapped
  diagnostics. `require("diagnostics").configure()` accepts style glyph and
  highlight overrides.

## Centred layout

no-neck-pain opens an empty pad on each side of the focused window, so the code
sits at `width = 100` columns in the middle of the screen. It starts off;
`<leader>wc` toggles it. It reflows around splits and resizes, and treats
neo-tree, aerial, oil and dap-view as layout integrations rather than ordinary
windows. The pads are unlisted `nofile` buffers with no number column, so the
buffer picker, the terminal toggle and leap ignore them. The plugin's own
mappings are off because they carry no descriptions; its commands remain
(`:NoNeckPain`, `:NoNeckPainWidthUp`, `:NoNeckPainWidthDown`).

## Explorer

Two file views: oil is a buffer of the directory in a float, and neo-tree is the
project sidebar.

- `<leader>e` opens oil in a float. Editing the buffer edits the filesystem, and
  `<leader>p` inside it saves a clipboard image.
- `<leader>E` toggles the neo-tree sidebar, revealing the current file. The tree
  follows the active buffer, and refreshes on file writes and on external
  changes.
- The sidebar is the filesystem source only. Buffer and git status views are
  not loaded, and the tree carries no git decorations.
- Dotfiles are shown, gitignored paths stay hidden until `H`.
- Icons come from mini.icons through the mocked nvim-web-devicons, so the tree
  and the statusline agree.

The tree's own mappings are buffer-local and stay out of mini.clue. The
`neo-tree` filetype is in the pane table, so the statusline shows `NEO-TREE`, the
buffer pickers skip it, and the window is excluded from leap and the terminal
toggle.

## Toggles

| Key | Feature | State |
| :--- | :--- | :--- |
| `<leader>tw` | wrap | `wrap` |
| `<leader>ts` | spell | `spell` |
| `<leader>tn` | relative numbers | `relativenumber` plus `vim.w.relativenumber_enabled` for insert mode |
| `<leader>td` | diagnostics | `vim.diagnostic.enable()` |
| `<leader>tD` | inline diagnostics | custom inline extmarks |
| `<leader>ti` | inlay hints | `vim.lsp.inlay_hint` |
| `<leader>tc` | cursor word | `vim.b.minicursorword_disable` |
| `<leader>tF` | autoformat (global) | module state in `tools/format.lua` |
| `<leader>tA` | autoformat (filetype) | module state in `tools/format.lua` |
| `<leader>tp` | Typst preview | buffer-local, Typst only |

No `vim.g.disable_*` or `vim.g.*_enabled` flags are read across files.

## Commands

`:Mes`, `:StartupTime`, `:ProjectRoot`, `:LspHealth`, `:GenerateCompileFlags`,
`:Format` (`:Format!` saves), `:OilPasteImage`, `:Notifications`, `:SmartRename`,
`:DiagnosticStyle` (with no argument it cycles), `:DiagnosticOverlay`, `:Neotree`. `:lsp restart` is built in. `:LspHealth` opens its own pane, so `q`
closes it like help or the notification history. `:Starter` and the tabline are
available when the disabled modules in `ui/init.lua` are uncommented.

## Language support

| Language | Server | Formatter | Linter |
| :--- | :--- | :--- | :--- |
| Rust | rust-analyzer (rustaceanvim) | rustfmt | clippy |
| Zig | zls (Wayland wrapper) | zig fmt | zls |
| C / C++ | clangd (clangd_extensions) | clang-format | cppcheck |
| Nix | nixd | nixfmt | statix, deadnix |
| Python | pyright | isort, black | pyright |
| JavaScript / TypeScript | vtsls, eslint, emmet_ls | prettierd | eslint |
| Lua | lua-language-server | stylua | lua-language-server |
| Typst | tinymist, harper_ls | typstyle | tinymist, harper_ls |
| QML / QtQuick | qmlls (QtQuick wrapper) | none | qmlls |
| Java | jdtls (nvim-jdtls) | google-java-format | jdtls |
| Kotlin | kotlin-language-server | ktlint | ktlint |
| Go | gopls | gopls | gopls |
| Markdown | marksman, harper_ls | prettierd | harper_ls |
| HTTP / REST | none (kulala.nvim) | none | none |

jdtls roots a file at its project marker when there is one, otherwise at the
file's own directory, so a lone Java file still gets a server. Neotest
adapters cover Python, Go, Rust, Java and Lua; their toolchains come from each
project's development shell.

## Migration from the NVF build

What changed:

- NVF is gone. `NVIM_APPNAME=nvf`, the `~/.config/nvf` links and the
  `dofile(stdpath("config"))` escape hatch are removed. `~/.config/nvim` is now
  the real config path.
- zline, sshinator and startinator are no longer loaded from `$HOME`. The
  statusline is built in, and the `vim._core.ui2.cmd` handler poke is gone.
- The five state globals are gone: `relativenumber_enabled`,
  `disable_autoformat`, `disable_autoformat_ft`, `minicursorword_disable` and
  `java_debug_bundles`. Autoformat state lives in `tools/format.lua`, the Java
  bundles arrive in `NVIM_JAVA_BUNDLES`.
- `smart_enter.lua` is gone. Comment continuation is `formatoptions` `r`; list
  continuation lives in `edit/enter.lua`.
- `:Mes`, `:Format`, `:LspHealth`, `:GenerateCompileFlags`, `:OilPasteImage` and
  `:SmartRename`, and every keybinding, still work.

Needs a rebuild:

- The package, plugin list and PATH are Nix changes. Run the normal rebuild
  once.

State directories moved:

- Because `NVIM_APPNAME` is no longer `nvf`, `stdpath("data")`,
  `stdpath("state")` and `stdpath("cache")` now point at `nvim` instead of
  `nvf`. Oldfiles, shada, undo history and LSP caches start empty unless copied:

  ```sh
  cp -a ~/.local/share/nvf/. ~/.local/share/nvim/
  cp -a ~/.local/state/nvf/. ~/.local/state/nvim/
  cp -a ~/.cache/nvf/. ~/.cache/nvim/
  ```

- `~/.config/nvf` is no longer linked; the old link can be deleted.
