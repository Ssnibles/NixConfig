# Development Shells

Each language has one shell body in
[`templates/<name>/shell.nix`](../../templates/), and each template directory
is a standalone flake. A project created from a template has a single
`nixpkgs` input and no dependency on this repository at run time.

The repository imports the same `shell.nix` files, so
`nix develop ~/NixConfig#rust` and a project's `nix develop` use the same
definition. There is no devenv, no shared shell library, and no second package
set.

Language toolchains live in the template shells, so each project pins its own
compiler, language server and test runner. A small set of cross-project tools
is installed globally by
[`modules/features/apps/development.nix`](../../modules/features/apps/development.nix):
Python 3, uv, Typst, the Nix formatters and version control tools.

## Quick reference

| Task | File to edit |
| :--- | :--- |
| Change cross-project tools installed globally | `modules/features/apps/development.nix` |
| Add, remove, or replace a project tool | `shell.nix` |
| Add a library to `LD_LIBRARY_PATH` | `shell.nix` |
| Add an environment variable | `shell.nix` |
| Add custom commands such as `build`, `check`, or `lint` | `shell.nix` |
| Change a package version | `flake.nix` (overlay) or `shell.nix` (versioned attribute) |
| Pin or move nixpkgs | `flake.nix` and `flake.lock` |
| Add another system | `flake.nix` |
| Change the recommended first command | `shell.nix`, `meta.firstCommand` |
| Add a shell for a new language | `templates/<name>/` |

## Standard workflow

Create a project once:

```bash
cargo new my-app
cd my-app
dev-init . -l rust          # copies flake.nix, shell.nix and .envrc
direnv allow                # once per .envrc
```

Day to day:

```bash
cd my-app          # direnv enters the shell
cargo test
cargo run
exit               # or just close the terminal
```

Without direnv:

```bash
nix develop
cargo test
exit
```

After editing `shell.nix` or `flake.nix`:

```bash
direnv reload               # plain direnv; nix-direnv usually reloads itself
```

`direnv reload` touches `.envrc`, which invalidates the nix-direnv cache, so
the next load rebuilds the shell. That is expected and takes a few seconds on
this repository. The global warning timeout is 15s for that reason.

After changing an input URL or adding an input:

```bash
nix flake lock              # writes the new flake.lock
direnv reload
```

To move the package set forward:

```bash
nix flake update            # every input
nix flake update nixpkgs    # only nixpkgs
direnv reload
```

Run one command without staying in the shell, which is also the form to use in
CI:

```bash
nix develop --command cargo test
nix develop --command sh -c 'echo "$PATH"'
```

The project contains four files that matter:

| File | Purpose |
| :--- | :--- |
| `flake.nix` | Inputs, system, and the `devShells` output |
| `shell.nix` | Packages, environment variables, and `shellHook` |
| `.envrc` | `use flake` and `watch_file shell.nix` |
| `flake.lock` | The exact revisions the project uses |

Commit `flake.nix`, `shell.nix`, `flake.lock` and `.envrc`. A teammate can then
clone the project and run `direnv allow` with no other setup.

### Inspecting a shell

See what a shell provides without entering it:

```bash
nix develop --command printenv | sort
nix develop --command sh -c 'echo "$PATH" | tr : "\n"'
```

`nix print-dev-env` prints the environment that `nix develop` applies, which
is useful when comparing two shells or debugging a missing variable.

## Ad-hoc shells

From anywhere, without creating a project:

```bash
nix develop ~/NixConfig#rust
nix develop ~/NixConfig#go
nix develop ~/NixConfig#python
```

From the repository itself:

```bash
cd ~/NixConfig
nix develop        # the default shell
```

For a single package without a shell:

```bash
nix shell nixpkgs#ripgrep
```

## Available shells

| Shell | Provides | First command |
| :--- | :--- | :--- |
| `default` | The repository itself: Nix, Lua, Rust, Typst, Python, Node, Wayland headers, pre-commit hook | `nix flake check` |
| `nix` | `nixfmt`, `statix`, `deadnix`, `nil`, `nix-tree` | `nix flake check` |
| `rust` | `rustc`, `cargo`, `clippy`, `rustfmt`, `rust-analyzer`, `cargo-nextest` | `cargo run` |
| `go` | `go`, `gopls`, `gotools`, `go-tools`, `delve` | `go run .` |
| `python` | `python3`, `uv`, `ruff`, `basedpyright` | `uv run python main.py` |
| `node` | `nodejs`, `pnpm`, `typescript`, `typescript-language-server`, `prettier` | `pnpm dev` |
| `c` | `gcc`, `cmake`, `ninja`, `gdb`, `clang-tools`, `ccls`, `valgrind` | `cmake -S . -B build && cmake --build build` |
| `zig` | `zig`, `zls` | `zig build run` |
| `lua` | `lua5_4`, LuaRocks 5.4, `lua-language-server`, `stylua` | `lua main.lua` |
| `typst` | `typst`, `tinymist`, `typstyle` | `typst compile main.typ` |
| `godot` | `godot_4`, Rust with `rust-analyzer` and `cargo-watch`, `gdtoolkit_4`, `pkg-config`, `libclang` | `godot --editor --path .` |
| `esp32` | `arduino-cli`, `esptool`, `picocom`, clangd, and the `esp-*` helpers | `esp-compile` |

Every shell except `default` comes from `templates/<name>/shell.nix`.
`default` is composed from the `nix`, `lua`, `rust`, `typst`, `python` and `node` entries in
[`modules/core/devshells.nix`](../../modules/core/devshells.nix), plus the
repository tooling.

`dev-init --list` prints the same list with each shell's first command.

## The project flake

A generated project is a normal flake with one input:

```nix
{
  description = "A Rust development environment";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = import ./shell.nix { inherit pkgs; };
    };
}
```

The shell itself is next to it:

```nix
# shell.nix
{
  pkgs ? import <nixpkgs> { },
}:
pkgs.mkShell {
  packages = with pkgs; [
    cargo
    rustc
    rustfmt
    clippy
    rust-analyzer
    # ...
  ];

  RUST_BACKTRACE = "1";

  meta = {
    description = "Rust with cargo, clippy, rustfmt and rust-analyzer";
    firstCommand = "cargo run";
  };
}
```

The `.envrc` is just:

```bash
use flake
watch_file shell.nix
```

`watch_file` makes nix-direnv reload when the shell file changes, since
`nix-direnv` watches `flake.nix` and `flake.lock` itself.

Nothing in the project references NixConfig, so it keeps working if this
repository changes or disappears. The `shell.nix` also works with plain
`nix-shell shell.nix` on a machine that has a `<nixpkgs>` channel.

## Changing a project's shell

Everything below goes in the project's own files. Editing a template in
NixConfig does not change projects that were created from it.

### Add a package

Add it to `packages` in `shell.nix`:

```nix
packages = with pkgs; [
  cargo
  rustc
  wasm-pack
];
```

### Remove a package

Delete it from the list. If the package comes from `nixpkgs` and is pulled in
by something else, for example as a `buildInput`, removing the explicit entry
may not remove it from the closure. Check with:

```bash
nix develop --command sh -c 'command -v valgrind'
```

To remove a tool without editing `shell.nix`, filter it in `flake.nix`:

```nix
devShells.${system}.default =
  (import ./shell.nix { inherit pkgs; }).overrideAttrs (old: {
    nativeBuildInputs = builtins.filter (
      p: (p.pname or "") != "valgrind"
    ) old.nativeBuildInputs;
  });
```

### Change a package version

Use a versioned `nixpkgs` attribute in `shell.nix`:

```nix
packages = with pkgs; [
  nodejs_22
  pnpm
];
```

Or apply an overlay in `flake.nix`, which changes the package for the whole
shell, including anything that depends on it:

```nix
let
  pkgs = nixpkgs.legacyPackages.${system}.extend (final: prev: {
    nodejs = prev.nodejs_22;
  });
in
{
  devShells.${system}.default = import ./shell.nix { inherit pkgs; };
}
```

To change a package that takes arguments, use its `override`. The argument
names come from the package definition:

```nix
packages = [
  (pkgs.neovim.override {
    withPython3 = false;
    withRuby = false;
  })
];
```

To rebuild a package with different attributes, use `overrideAttrs`:

```nix
packages = [
  (pkgs.ripgrep.overrideAttrs (old: {
    doCheck = false;
  }))
];
```

### Replace a package with another derivation

If the replacement is in `nixpkgs`, use an overlay as shown above. If it is
not in `nixpkgs` at all, build it in `shell.nix` and put the derivation in
`packages` directly:

```nix
packages = [
  (pkgs.callPackage ./tools/my-tool.nix { })
];
```

### Add a library

Use `buildInputs` for libraries that need to be on `LD_LIBRARY_PATH`:

```nix
buildInputs = with pkgs; [
  openssl
  zlib
];
```

Use `packages` for tools that need to be on `PATH`. A package that ships both
a library and a binary can go in either; `buildInputs` keeps it out of
`nativeBuildInputs`, which matters when cross-compiling.

To inherit everything a package was built with:

```nix
inputsFrom = [ pkgs.foo ];
```

### Add an environment variable

Any attribute that is not one of the `mkShell` arguments becomes an exported
variable:

```nix
DATABASE_URL = "postgres://localhost/dev";
RUST_LOG = "debug";
```

Names with dashes need quoting:

```nix
"MY-VAR" = "value";
```

### Add shell setup

`shellHook` runs when the shell is entered, and again on `direnv reload`:

```nix
shellHook = ''
  echo "Rust toolchain ready"
  export CARGO_TARGET_DIR="$PWD/target"
'';
```

Keep it fast. It runs on every entry, and slow commands make `cd` feel slow
under `direnv` and `nix develop`. Put expensive setup in a script that you run
yourself.

Shell functions and aliases defined in `shellHook` are available under
`nix develop`. With `direnv`, only the environment is carried over, so use a
script in `packages` for anything you rely on in an interactive shell.

### Add custom commands

Put a script in `packages`, and it appears on `PATH` like any other tool:

```nix
{
  pkgs ? import <nixpkgs> { },
}:
let
  check = pkgs.writeShellScriptBin "check" ''
    set -eu
    cargo fmt --check
    cargo clippy --all-targets -- -D warnings
    cargo test "$@"
  '';

  build = pkgs.writeShellScriptBin "build" ''
    set -eu
    cargo build --release "$@"
  '';
in
pkgs.mkShell {
  packages = with pkgs; [
    cargo
    rustc
    rustfmt
    clippy
    rust-analyzer
    check
    build
  ];

  meta.firstCommand = "build";
}
```

`writeShellScriptBin` is a thin wrapper. For larger scripts, use
`writeShellApplication`, which can pin the tools the script uses and run
`shellcheck` at build time:

```nix
  lint = pkgs.writeShellApplication {
    name = "lint";
    runtimeInputs = with pkgs; [
      cargo
      clippy
    ];
    text = ''
      cargo clippy --all-targets -- -D warnings
    '';
  };
```

The same pattern works for a formatter, a docs build, a database reset, or a
deploy script. If a project already uses `just` or `make`, add the tool and a
`justfile` instead:

```nix
packages = with pkgs; [
  just
];
```

```text
# justfile
test:
    cargo fmt --check
    cargo test
```

### Manage the project environment

Some tools need project-local state. Set it in `shell.nix` so every entry
agrees:

```nix
shellHook = ''
  export UV_PROJECT_ENVIRONMENT="$PWD/.venv"
  export CARGO_TARGET_DIR="$PWD/target"
'';
```

The Python template does this already for `uv`. The ESP32 template keeps its
Arduino cores inside the project so each project pins its own version.

### Support more systems

The generated flake hardcodes `x86_64-linux`. Replace the single `system` with
a list:

```nix
outputs =
  { nixpkgs, ... }:
  let
    systems = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  in
  {
    devShells = nixpkgs.lib.genAttrs systems (system: {
      default = import ./shell.nix {
        pkgs = nixpkgs.legacyPackages.${system};
      };
    });
  };
```

`nix develop` then picks the matching shell for the current machine.

### Update a project from a newer template

A project owns its copy. To pull in a template change, compare the two files
and copy the parts you want:

```bash
diff -u ~/NixConfig/templates/rust/shell.nix shell.nix
```

Then edit `shell.nix` and run `direnv reload`. Copying the whole file
overwrites your own additions.

## Pinning and updating

`flake.lock` pins inputs, not packages. A pin always means "this input, at
this revision", so pinning one package means choosing which input supplies it.

`flake.nix` chooses the branch or revision. `flake.lock` records the exact
commit. Do not edit the lock by hand; commit it with the project.

Move to the latest revision of the current branch:

```bash
nix flake update            # every input
nix flake update nixpkgs    # only nixpkgs
```

Pin an exact revision in `flake.nix`:

```nix
inputs.nixpkgs.url = "github:nixos/nixpkgs/<commit>";
```

Follow another flake's nixpkgs so the project shares one package set:

```nix
{
  inputs = {
    my-stack.url = "github:me/my-stack";
    nixpkgs.follows = "my-stack/nixpkgs";
  };

  outputs =
    { nixpkgs, ... }:
    # ...
}
```

Add another input, such as an overlay, and use it to build the package set:

```nix
{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, rust-overlay, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        overlays = [ rust-overlay.overlays.default ];
      };
    in
    {
      devShells.${system}.default = import ./shell.nix { inherit pkgs; };
    };
}
```

Run `nix flake lock` after adding an input.

### Pinning one package

If the version you want exists in the current nixpkgs, name the attribute in
`shell.nix`. No lock change is involved because the package comes from the
same pinned input:

```nix
packages = with pkgs; [
  nodejs_22
];
```

If you need a revision that does not have that attribute, add a second nixpkgs
input and overlay the name in `flake.nix`:

```nix
{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-old.url = "github:nixos/nixpkgs/<commit>";
  };

  outputs =
    { nixpkgs, nixpkgs-old, ... }:
    let
      system = "x86_64-linux";
      old = nixpkgs-old.legacyPackages.${system};
      pkgs = nixpkgs.legacyPackages.${system}.extend (final: prev: {
        go = old.go;
      });
    in
    {
      devShells.${system}.default = import ./shell.nix { inherit pkgs; };
    };
}
```

The second input has its own entry in `flake.lock`. Move only that pin with:

```bash
nix flake update nixpkgs-old
```

This can mix libc and C++ runtime versions. It is usually safe for standalone
tools such as Go, Node, and Rust, but it can break libraries. For a coherent
old toolchain, pin the whole `nixpkgs` input instead.

If the package comes from its own flake, pass it to `shell.nix` instead of
overlaying it:

```nix
# flake.nix
devShells.${system}.default = import ./shell.nix {
  inherit pkgs;
  extraPackages = [ my-tools.packages.${system}.my-tool ];
};
```

```nix
# shell.nix
{
  pkgs ? import <nixpkgs> { },
  extraPackages ? [ ],
}:
pkgs.mkShell {
  packages = (with pkgs; [ cargo rustc ]) ++ extraPackages;
}
```

The flake input is pinned in `flake.lock`, so the package moves only when you
run `nix flake update my-tools`.

Test a pin without editing the lock:

```bash
nix develop --override-input nixpkgs github:nixos/nixpkgs/<commit>
```

## Adding a shell

A shell is a directory under [`templates/`](../../templates/) with an
`.envrc`, a `flake.nix`, and a `shell.nix`.

1. Create the directory and the environment file:

```bash
mkdir -p templates/ruby
printf 'use flake\nwatch_file shell.nix\n' > templates/ruby/.envrc
```

2. Write the shell. The `meta` block is what `dev-init --list` shows:

```nix
# templates/ruby/shell.nix
{
  pkgs ? import <nixpkgs> { },
}:
pkgs.mkShell {
  packages = with pkgs; [
    ruby
    bundler
    ruby-lsp
  ];

  meta = {
    description = "Ruby with bundler and ruby-lsp";
    firstCommand = "bundle exec ruby main.rb";
  };
}
```

3. Copy the standard flake wrapper, changing only the description:

```nix
# templates/ruby/flake.nix
{
  description = "A Ruby development environment";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = import ./shell.nix { inherit pkgs; };
    };
}
```

The repository's `devShells.ruby` and `dev-init` pick the directory up
automatically. Add a row to the tables in `README.md` and this page, then run
`./assets/update_diagram.sh`.

| Field | Meaning |
| :--- | :--- |
| `packages` | Tools placed on the shell `PATH` |
| `buildInputs` | Libraries for `LD_LIBRARY_PATH` |
| `inputsFrom` | Build inputs inherited from other derivations |
| `shellHook` | Commands run on entry |
| other attributes | Exported as environment variables, such as `RUST_BACKTRACE` |
| `meta.description` | One line summary for `dev-init --list` |
| `meta.firstCommand` | Command `dev-init` suggests after scaffolding |

### Boilerplate

Use the language's own scaffolder for name-sensitive files:

```bash
cargo new my-app
uv init my-app
pnpm create vite my-app --template vanilla-ts
go mod init my-app
zig init
```

Then add the flake with `nix flake init -t ~/NixConfig#rust` and run
`nix flake lock`. This avoids name placeholders and avoids clashes with
`Cargo.toml`, `package.json`, `pyproject.toml`, and `.gitignore`.

`c` and `esp32` have no standard scaffolder, so their templates include a
small starter project. They also include a `.gitignore`, so run `dev-init` in
a new directory, or merge the file manually if one already exists.

`nix flake init` refuses to overwrite existing files. Use `dev-init` for a new
project, or run `nix flake init` in an empty directory before adding your own
source files.

## Removing a shell

Delete the template directory:

```bash
rm -rf templates/ruby
```

The repository's `devShells`, `dev-init`, and the flake templates all come
from the directory listing, so nothing else references it. Then:

1. Remove the row from the tables in `README.md` and this page.
2. Run `./assets/update_diagram.sh` to refresh the README diagram and tree.
3. Run `nix flake check` to confirm nothing else referenced the name.

Projects already created from the template keep their own `flake.nix` and
`shell.nix`, so they continue to work.

## The `dev-init` wrapper

`dev-init` is glue around the standard Nix commands. It does not contain
language-specific logic.

```bash
dev-init . -l rust             # add a flake to an existing project
dev-init my-c-project -l c     # create a project from a template with starter files
dev-init --list                # show the shells and first commands
```

Options:

| Flag | Meaning |
| :--- | :--- |
| `path` | Project directory, or `.` for the current directory |
| `-l, --language SHELL` | Which shell template to use |
| `-c, --config PATH` | NixConfig checkout (default `$DEV_INIT_CONFIG`, then `~/NixConfig`) |
| `--list` | Print the shells and their first command |
| `--git` | Run `git init` in the project |
| `--no-lock` | Skip `nix flake lock` |
| `--dry-run` | Print the commands without running them |

`dev-init` does not run `direnv allow`; it prints the command so the decision
stays explicit. Set `DEV_INIT_SKIP_LOCK=1` to skip the lock, which the checks
use.

## Repository shell

Entering the repository gives the `default` shell. It contains the Nix
tooling (`nixfmt`, `statix`, `deadnix`, `nil`), Fish, `boilerplate`,
`dev-init`, the Rust, Python, and Node toolchains, and the Wayland build
headers the zellij plugin needs. It is assembled from the template shells in
[`modules/core/devshells.nix`](../../modules/core/devshells.nix).

Fish is entered only for an interactive shell, so `nix develop --command ...`
still runs the command it was given. The pre-commit hook is installed on
entry, so the first commit after entering the shell runs the same checks as
`nix flake check`.

## Checks

`nix flake check` builds every shell (`devshell-<name>`), so a toolchain that
stops evaluating or stops building fails CI. The shells are the same files the
templates use, so a broken template fails here too.

The `dev-init` check uses a stand-in NixConfig flake so it runs offline. It
scaffolds every template, checks that `flake.nix`, `shell.nix` and `.envrc`
were copied, parses both Nix files, and runs `git init`.

In a project, check the shell without entering it:

```bash
nix develop --command true
```

## Troubleshooting

**A new file is not visible to the flake.** Nix only copies files that Git
tracks. Add it before evaluating:

```bash
git add path/to/file
```

With `jj`, run `jj status` to snapshot the working copy.

**`direnv` does not see a change.** Reload it:

```bash
direnv reload
```

If `.envrc` itself changed, run `direnv allow` once more.

**`error: flake does not provide attribute 'devShells.x86_64-linux.default'`.**
Check the shell name and the system:

```bash
nix flake show
```

The generated flake only defines `x86_64-linux` until you add more systems.

**`experimental Nix feature 'flakes' is disabled`.** Add the feature or use a
Nix build that has it enabled:

```bash
nix --extra-experimental-features "nix-command flakes" develop
```

**TLS or locale errors in a language tool.** A bare `mkShell` has no locale
archive and no CA bundle. The templates set `LANG`, `LOCALE_ARCHIVE` and
`SSL_CERT_FILE` for this reason. Copy those three lines into a hand-written
shell if you build one from scratch.

**A command works in `nix develop` but not under `direnv`.** Shell functions
and aliases from `shellHook` are not carried over. Put the command in
`packages` as a script instead.

**The shell is slow to enter.** `direnv` and `nix develop` evaluate the flake
on entry. A warm nix-direnv cache loads in milliseconds. A rebuild after
editing `flake.nix`, `flake.lock` or `.envrc` takes a few seconds. Keep
`shellHook` short and avoid `builtins.fetchTarball` in the shell. Use
`nix flake update` when you actually want new inputs.

**A package override breaks the build.** Overlays can mix libraries from
different nixpkgs revisions. Pin the whole package set if the package links
against native libraries, and keep overlays for standalone tools.

## Further reading

Determinate Systems and Zero to Nix:

- [Flakes](https://zero-to-nix.com/concepts/flakes/): inputs, outputs,
  `flake.lock`, and a `devShells` example written directly in `flake.nix`.
- [Development environments](https://zero-to-nix.com/concepts/dev-env/): what a
  Nix development environment is.
- [`nix develop`](https://zero-to-nix.com/start/nix-develop/): entering a
  shell, environment variables, `shellHook`, and `--command`.
- [Pinning dependencies](https://zero-to-nix.com/concepts/pinning/): pinning an
  input to an exact revision.
- [Init a flake](https://zero-to-nix.com/start/init-flake/): what `fh init`
  generates, with `devShells` in `flake.nix`.
- [Determinate Nix](https://docs.determinate.systems/determinate-nix): the
  installer and product documentation.
- [Flake templates](https://github.com/DeterminateSystems/flake-templates):
  the templates behind Determinate Nix.

Nix reference:

- [Declarative shell environments with `shell.nix`](https://nix.dev/tutorials/declarative-and-reproducible-developer-environments):
  the `shell.nix` and `mkShell` form used by the templates here.
- [Set up a development environment](https://nix.dev/tutorials/dev-environment):
  a shorter `shell.nix` walkthrough.
- [`nix develop` manual](https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-develop):
  every flag, including `--command`.
- [`nix-shell` manual](https://nix.dev/manual/nix/latest/command-ref/nix-shell):
  the pre-flake entry point that reads `shell.nix`.
- [`mkShell` reference](https://nixos.org/manual/nixpkgs/stable/#sec-pkgs-mkShell):
  the arguments used in `shell.nix`.

Determinate Systems documents flakes and `nix develop`, but not the
`flake.nix` plus `shell.nix` split. Their examples put `devShells` directly in
`flake.nix`. The split here keeps the shell reusable by
`modules/core/devshells.nix` and keeps `nix-shell shell.nix` working.

## Migrating an old project

Projects created by the previous `dev-init` have an `.envrc` that points
straight at `~/NixConfig#<shell>` and no project flake. To move to a
standalone project flake:

```bash
cd my-project
rm .envrc
dev-init . -l rust
direnv allow
```

Project flakes that call `nixconfig.lib.mkProjectFlake` or
`nixconfig.lib.mkDevShell` are from the previous design. Replace the
`flake.nix` with the template above and add its `shell.nix`, or remove the
flake and run `dev-init . -l <shell>`. The package lists are in
`templates/<shell>/shell.nix`.

Projects created before the flake migration have `devenv.nix`,
`devenv.yaml`, and `devenv.lock`. Remove those, then run `dev-init` as above.
The language settings to carry over are usually only the package list and any
scripts; the toolchain now comes from the shell.
