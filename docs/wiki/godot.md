# Godot 4 and Rust

Godot has no NixOS service. The desktop host enables `features.godot`, which
installs the editor and the tools the Rust bindings need:

| Tool | Purpose |
| :--- | :--- |
| `godot_4` | Godot 4 editor |
| `gdtoolkit_4` | `gdformat`, `gdlint` and the GDScript parser |
| `cargo-watch` | Rebuilds the Rust library on save |
| `pkg-config`, `libclang` | gdext's build script finds native headers and runs bindgen |

The module also sets `LIBCLANG_PATH` for gdext builds outside a project shell.
`programs.nix-ld` in `modules/features/system/base.nix` lets prebuilt GDExtension
addons from the Asset Library load their FHS shared libraries. Add missing
libraries to `programs.nix-ld.libraries` there.

## Project shell

Each Godot project gets its own flake shell from the `godot` template:

```bash
cd my-godot-project
dev-init . -l godot
direnv allow
godot --editor --path .
```

The shell contains Godot 4, the GDScript tools, Rust with `rust-analyzer` and
`cargo-watch`, plus `pkg-config` and `libclang` with `LIBCLANG_PATH`. Godot
does not compile Rust; `cargo` builds the `cdylib`, and Godot loads the
resulting `.so` as a GDExtension.

Add `server.pipe` to the project's `.gitignore`; it is the Neovim server socket
described below.

## Editing in Neovim

Godot's built-in text editor can stay unused. Open the Rust crate or project
root in Neovim and treat Godot as the scene editor and runtime.

### Rust with gdext

`rust-analyzer` is configured by `rustaceanvim` and works as it does in any
Rust project. Build the extension continuously in a tmux or zellij pane:

```bash
cargo watch -x build
```

Saving a `.rs` file rebuilds the shared library. Godot 4 reloads the changed
classes when the editor regains focus.

### GDScript and shaders

Neovim starts a server at `<project>/server.pipe` when it opens a file under a
directory containing `project.godot`. Point Godot at it in **Editor -> Editor
Settings -> Text Editor -> External**:

- **Use External Editor**: On
- **Exec Path**: `nvim`
- **Exec Flags**:

```text
--server {project}/server.pipe --remote-send "<C-\><C-N>:e {file}<CR>:call cursor({line}+1,{col})<CR>"
```

Godot opens the file and cursor position in the running Neovim instance for
that project. Start Neovim inside the project first so the pipe exists. If the
Godot editor starts after a `.gd` file was opened, return focus to Neovim to
retry the language server connection.

### GDScript language server

While the Godot editor is open it serves GDScript completion and diagnostics on
`127.0.0.1:6005`. `modules/features/nvim-src/lsp/gdscript.lua` probes that port
and attaches to `.gd` files in a project with `project.godot`, so opening a
GDScript file without Godot running does not produce a connection warning.

The `gdscript` and `gdshader` treesitter parsers are installed by
`neovim.nix`. `conform.nvim` runs `gdformat` and `nvim-lint` runs `gdlint` when
`gdtoolkit_4` is available.
