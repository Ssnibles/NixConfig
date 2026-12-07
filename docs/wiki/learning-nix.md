# Learning Nix, NixOS & the Flake Ecosystem

This page is a reading path, not a link dump. Each stage has a short first
read, a reference to keep open, and an exercise you can run in this
repository. Start at the first stage you cannot already complete.

Three terms are easy to blur:

- **Nix** is the package manager, the store and the language.
- **NixOS** is a Linux distribution assembled from Nix modules.
- **Flakes** are a pinned input and output format used by both.

This repository uses all three, with `flake-parts` and the dendritic pattern
on top. The pages linked here are the ones worth keeping; search results and
older blog posts often describe `nix-env` and channels, which this repository
does not use.

---

## If you only read three things

1. [Nix language basics](https://nix.dev/tutorials/nix-language): syntax,
   values, functions, imports and the evaluation model.
2. [First steps](https://nix.dev/tutorials/first-steps/): shells, scripts and
   pinning, one short page at a time.
3. [Module system deep dive](https://nix.dev/tutorials/module-system/deep-dive):
   options, imports, priorities and `mkIf`, which is how this repository is
   wired.

Keep the [Nix manual](https://nix.dev/manual/nix/latest/),
[NixOS manual](https://nixos.org/manual/nixos/stable/) and
[Nixpkgs manual](https://nixos.org/manual/nixpkgs/stable/) open as references.
Do not read them end to end.

---

## Stage 0: The mental model

Most Nix confusion is a missing model, not missing syntax. Learn these five
ideas first.

| Idea | What it means |
| :--- | :--- |
| Store path | Every build result lands in `/nix/store/<hash>-<name>`. The hash covers the inputs, so identical inputs produce the same path. |
| Derivation | A build recipe, stored as a `.drv` file. Realising it produces one or more store paths. |
| Pure evaluation | Evaluation reads files and flake inputs, not the ambient environment. `--impure` exists for the exceptions. |
| Lazy evaluation | Values are forced only when needed. This is why `nix eval` can be fast, and why a bad recursion is only discovered on the attribute you touch. |
| Profile and generation | A profile is a symlink into the store. Each switch creates a new generation and leaves older ones available for rollback. |

- [How Nix works](https://nixos.org/guides/how-nix-works/): the shortest
  explanation of the store, the daemon and build isolation.
- [nix.dev concepts](https://nix.dev/concepts/): flakes, the FAQ and the
  vocabulary the rest of the documentation assumes.
- [Glossary](https://nix.dev/reference/glossary): use it when a guide uses a
  term you have not met.
- [Store paths](https://nix.dev/manual/nix/latest/store/store-path): what the
  hash is computed from and why a path is immutable.
- [Lazy evaluation in Nix](https://nixcademy.com/posts/what-you-need-to-know-about-laziness/):
  the practical consequences, including infinite recursion.
- [Eelco Dolstra's thesis](https://edolstra.github.io/pubs/phd-thesis.pdf):
  the opening chapters if you want the formal model behind the store.

> [!TIP]
> `nix repl` is the fastest way to test a belief. Use `:t` for a type, `:p`
> to print a value, `:?` for help, and `:ll` to list the last result.

---

## Stage 1: The Nix language

The language is small: values, functions, attribute sets, lists, strings,
paths, `let`, `with`, `if`, `import` and a few operators. The difficulty is
the idioms, not the grammar.

Start with [Nix language basics](https://nix.dev/tutorials/nix-language), then
use one of these when you need a second explanation:

- [Nix 1p](https://github.com/tazjin/nix-1p): a one page reference with
  syntax, operators, builtins and common patterns.
- [Learn X in Y minutes: Nix](https://learnxinyminutes.com/docs/nix/): a
  single annotated file if you already know another functional language.
- [A tour of Nix](https://nixcloud.io/tour/): interactive exercises in the
  browser.
- [Nix Pills](https://nixos.org/guides/nix-pills/): builds the store and
  derivation model from first principles. It predates flakes, which is fine
  for the language and the store.
- [Nix shorts](https://github.com/justinwoo/nix-shorts): small, focused
  examples for common tasks.

Reference:

- [Language overview](https://nix.dev/manual/nix/latest/language/): syntax,
  values, constructs and operators.
- [Builtins](https://nix.dev/manual/nix/latest/language/builtins):
  `builtins.*`, including the string, path and attribute set helpers.
- [Derivations](https://nix.dev/manual/nix/latest/language/derivations): how a
  derivation is written and what `mkDerivation` adds.
- [Noogle](https://noogle.dev/): search `lib.*` and `builtins.*` by name or
  type. More useful than reading `lib/default.nix` by hand.
- [`lib` source](https://github.com/NixOS/nixpkgs/blob/master/lib/default.nix):
  the final answer when Noogle is not specific enough.

Practice in the REPL:

```bash
nix repl nixpkgs#legacyPackages.x86_64-linux
```

```nix
lib.version
hello.name
builtins.typeOf 1
builtins.attrNames { a = 1; b = 2; }
map (x: x * 2) [ 1 2 3 ]
```

Then load this repository and inspect its outputs:

```bash
nix repl
```

```nix
:lf .
nixosConfigurations.desktop.config.networking.hostName
nixosConfigurations.desktop.config.system.build.toplevel.drvPath
```

### Language traps worth knowing early

| Trap | What happens | What to do |
| :--- | :--- | :--- |
| `rec` by default | `{ a = 1; b = a; }` cannot see `a` | Use `rec { ... }` or, better, `let` bindings outside the set |
| `with pkgs` shadowing | A local name hides a package or the other way round | Prefer explicit `pkgs.` in modules and library code |
| Strings and paths | `./file` is a path, `"./file"` is a string | Interpolate a path when a string is required |
| Derivation versus store path | `pkgs.hello` is a derivation, `"${pkgs.hello}"` is a store path string | Only coerce when passing to a shell script or environment variable |
| List and set updates | `++` joins lists, `//` merges attribute sets | They do not do the same thing and do not nest |
| Laziness | A broken branch may not fail until something forces it | Test the exact attribute you changed |
| `import` versus `callPackage` | `import ./x.nix` returns whatever the file returns | `callPackage` supplies named arguments from a package set |
| `null` in strings | `"${null}"` fails | Guard with `lib.optionalString` or a default |

> [!NOTE]
> In this repository, `<nixpkgs>` is not on `NIX_PATH`. Examples from older
> posts that start with `with import <nixpkgs> {};` will fail. Use a flake
> reference such as `nixpkgs#hello`, or `builtins.getFlake "nixpkgs"` inside
> an expression.

---

## Stage 2: The CLI, the store and profiles

Read the [first steps](https://nix.dev/tutorials/first-steps/) series in
order. It covers ad hoc shells, declarative shells, reproducible scripts and
pinning nixpkgs, which is the whole daily loop in miniature.

| Question | Command |
| :--- | :--- |
| What does this flake provide? | `nix flake show --all-systems` |
| Which inputs and revisions does it use? | `nix flake metadata` |
| What would this build without building it? | `nix build --dry-run .#<installable>` |
| Evaluate one value | `nix eval .#<attribute>` |
| Run a command from a package without installing it | `nix shell nixpkgs#jq -c jq --version` |
| Run a package's main program | `nix run nixpkgs#cowsay -- hello` |
| Enter the repository shell | `nix develop ~/NixConfig#nix` |
| How large is the closure? | `nix path-info -rSh .#<installable>` |
| Why is this path in the closure? | `nix why-depends .#<installable> /nix/store/<path>` |
| Which changes between two generations? | `nix store diff-closures <old> <new>` |
| Which package provides this binary? | `nix-locate --whole-name bin/<name>` |
| Browse a closure interactively | `nix-tree .#<installable>` |
| Remove old generations | `nh clean all` or `sudo nix-collect-garbage --delete-older-than 30d` |

References:

- [`nix build`](https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-build),
  [`nix eval`](https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-eval),
  [`nix search`](https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-search)
  and [`nix profile`](https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-profile):
  the commands you will use most.
- [`nix store`](https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-store)
  and [`nix store gc`](https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-store-gc):
  store inspection and cleanup.
- [`nix.conf`](https://nix.dev/manual/nix/latest/command-ref/conf-file):
  substituters, trusted users, parallelism and experimental features.
- [NixOS: garbage collection](https://nixos.org/manual/nixos/stable/#sec-nix-gc):
  the generation and GC model in NixOS terms.

Helpful tools, all of which fit the "show me what Nix did" habit:

- [nix-tree](https://github.com/utdemir/nix-tree): interactive closure
  browser, sorted by size.
- [nix-diff](https://github.com/Gabriella439/nix-diff): explains why two
  derivations differ, attribute by attribute.
- [nh](https://github.com/nix-community/nh): a friendlier front end for
  `nixos-rebuild`, `home-manager` and cleanup. `build.sh` uses it when it is
  available.
- [nix-index and nix-locate](https://github.com/nix-community/nix-index): find
  the package that owns a file. This repository includes the weekly
  `nix-index-database`, so `nix-locate` works without a local index build.
- [comma](https://github.com/nix-community/comma): `, cowsay hello` runs a
  package from nixpkgs without a shell.

Practice:

```bash
nix flake metadata
nix flake show --all-systems
nix eval --raw .#nixosConfigurations.desktop.config.system.build.toplevel.outPath
nix path-info -rSh .#nixosConfigurations.desktop.config.system.build.toplevel | sort -k2 -h | tail
```

---

## Stage 3: NixOS and the module system

A NixOS configuration is a set of modules merged into one `config` attribute
set. Each module can declare options, define values, import other modules and
attach conditions with `mkIf`. The merge is where most of the power and most
of the surprise live.

Start here:

- [NixOS manual](https://nixos.org/manual/nixos/stable/): installation,
  services, users, networking and the option reference.
- [Writing NixOS modules](https://nixos.org/manual/nixos/stable/#sec-writing-modules):
  the formal rules for `options`, `config` and `imports`.
- [A basic module](https://nix.dev/tutorials/module-system/a-basic-module):
  the smallest useful module, with an option and a conditional setting.
- [Module system deep dive](https://nix.dev/tutorials/module-system/deep-dive):
  priorities, `mkDefault`, `mkForce`, `mkBefore`, `mkAfter`, types and the
  order definitions are merged in.
- [NixOS option search](https://search.nixos.org/options): the option name,
  type, default and declaration for any NixOS release.
- [MyNixOS](https://mynixos.com/): packages, options and Home Manager options
  in one search.
- [NixOS Wiki](https://wiki.nixos.org/): community recipes and hardware
  notes. Treat it as a starting point, not a specification.

The module system in this repository:

| Piece | Location |
| :--- | :--- |
| Flake inputs and the top level `mkFlake` call | `flake.nix` |
| Automatic module import | `inputs.import-tree ./modules` in `flake.nix` |
| Host list and host module assembly | `hosts/default.nix` |
| Settings shared by every host | `hosts/shared.nix` |
| Profile that enables common features | `hosts/baseline.nix` |
| One host | `hosts/<host>/configuration.nix` |
| A feature module | `modules/features/<area>/<name>.nix` |
| A feature option | `options.features.<name>.enable` inside that module |
| A custom package | `modules/packages/<name>/default.nix` |
| Development shells | `templates/<language>/shell.nix` |
| Flake checks | `modules/core/checks.nix` |
| Formatting and hooks | `modules/core/formatting.nix` |

A feature module follows one shape. `modules/features/system/nvidia.nix` is a
short example: it declares `options.features.nvidia.enable`, then wraps its
configuration in `lib.mkIf cfg.enable`. Feature modules write to
`flake.nixosModules.shared`, and `hosts/default.nix` imports that group into
each host. Helper files in the same directories are pulled in by the module
that owns them. This is the dendritic pattern: the filesystem tree is the
module tree, so there is no central import list to maintain.

Ask the configuration questions directly instead of guessing:

```bash
# All feature options on one host
nix eval --json .#nixosConfigurations.desktop.options.features \
  | jq -r 'paths(scalars) | join(".")'

# Where is this option declared?
nix eval --json .#nixosConfigurations.desktop.options.features.nvidia.enable.declarations

# What values were defined, and by which modules?
nix eval --json .#nixosConfigurations.desktop.options.features.nvidia.enable.definitions

# What type does the option expect?
nix eval --raw .#nixosConfigurations.desktop.options.features.nvidia.enable.type.description
```

Practice: pick a feature, find its declaration, find its definitions, then
change one value for a single host and run `./build.sh test`. The test action
builds without switching, so a mistake does not touch the running system.

---

## Stage 4: Flakes

Flakes pin the inputs and make the outputs discoverable. The lock file is the
important part: `flake.nix` says where an input comes from, `flake.lock` says
exactly which revision was used.

- [Flakes concept](https://nix.dev/concepts/flakes): inputs, outputs, the lock
  file and the reproducibility claim.
- [Zero to Nix](https://zero-to-nix.com/): a guided, beginner-oriented
  introduction to flakes and the CLI from Determinate Systems.
- [Flake command reference](https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-flake):
  `show`, `check`, `update`, `metadata` and `lock`.
- [flake-parts](https://flake.parts/): the module system for `flake.nix`.
  This repository uses it to collect `perSystem` outputs and host
  configurations from many files.
- [import-tree](https://github.com/vic/import-tree): imports every `.nix` file
  under a directory, which is what makes the dendritic layout work.
- [Dendritic pattern](https://github.com/mightyiam/dendritic): the design
  argument behind one file per concern and no central imports.
- [Pinning nixpkgs](https://nix.dev/reference/pinning-nixpkgs): why a lock
  file is not the same as a version number.

Practice:

```bash
nix flake metadata
nix flake show --all-systems
nix flake check
nix flake update nixpkgs-unstable
```

> [!WARNING]
> `nix flake update` moves every input. Prefer `nix flake update <name>` when
> you only mean to move one, and use `./build.sh -u` when you deliberately
> want the full update. Either way, run `./build.sh test` before switching.

A flake in a Git repository only sees tracked files. If a new file seems
missing during evaluation, `git add` it first.

---

## Stage 5: Packaging

Packaging is where the language, the store and the module system meet. Read
the theory once, then copy a small package and change it.

- [Packaging existing software](https://nix.dev/tutorials/packaging-existing-software):
  the full workflow from source tarball to derivation, including hashes.
- [callPackage](https://nix.dev/tutorials/callpackage): how arguments are
  supplied by name and why packages are usually functions.
- [Nixpkgs manual: stdenv](https://nixos.org/manual/nixpkgs/stable/#chap-stdenv):
  phases, hooks, `nativeBuildInputs` and `buildInputs`.
- [Nixpkgs manual: fetchers](https://nixos.org/manual/nixpkgs/stable/#chap-pkgs-fetchers):
  `fetchurl`, `fetchFromGitHub`, `fetchgit` and fixed-output hashes.
- [Nixpkgs manual: functions library](https://nixos.org/manual/nixpkgs/stable/#chap-functions):
  the helpers you will see in real packages.
- [Nixpkgs manual: language support](https://nixos.org/manual/nixpkgs/stable/#chap-language-support):
  `buildGoModule`, `rustPlatform`, `python3Packages` and the other per-language
  builders.
- [Nixpkgs manual: trivial builders](https://nixos.org/manual/nixpkgs/stable/#chap-trivial-builders):
  `writeShellScriptBin`, `writeText` and `symlinkJoin`, useful for small
  wrappers before a full derivation is justified.
- [Nixpkgs `pkgs/README.md`](https://github.com/NixOS/nixpkgs/blob/master/pkgs/README.md):
  how nixpkgs itself is organised.
- [Nixpkgs contributing guide](https://github.com/NixOS/nixpkgs/blob/master/CONTRIBUTING.md):
  naming, metadata, tests and review expectations.
- [Customising packages in Nix](https://bobvanderlinden.me/customizing-packages-in-nix/):
  `overrideAttrs`, `override` and overlays, with the trade-offs.

Tools:

- [nix-init](https://github.com/nix-community/nix-init): generate a package
  from a repository URL, including the hash.
- [nix-update](https://github.com/Mic92/nix-update): bump a package version
  and its hashes.
- [nixpkgs-review](https://github.com/Mic92/nixpkgs-review): build the
  packages affected by a nixpkgs pull request.
- [nixfmt](https://github.com/NixOS/nixfmt),
  [statix](https://github.com/oppiliappan/statix) and
  [deadnix](https://github.com/astro/deadnix): formatting and linting. The
  `nix` development shell in `templates/nix/shell.nix` has all three.

Two examples in this repository are worth reading in full:

- `modules/packages/html-server/default.nix`: a small `buildGoModule` package
  with a wrapper and metadata.
- `modules/packages/grim/default.nix`: an `overrideAttrs` patch for one
  upstream bug, with the reason and removal condition in the comment.

Build a package that needs no source hash:

```nix
# greet.nix
{ writeShellScriptBin }:
writeShellScriptBin "greet" ''
  echo "hello from the store"
''
```

```bash
nix build --impure --expr \
  'let pkgs = import (builtins.getFlake "nixpkgs") {}; in pkgs.callPackage ./greet.nix {}'
./result/bin/greet
```

`writeShellScriptBin` is a convenient teaching example. Real packages use
`stdenv.mkDerivation`, a fetcher with a hash, and the phases described in the
Nixpkgs manual.

---

## Stage 6: Running NixOS at scale

These are the tools you reach for once one machine works and you want ten, or
one machine that survives a reinstall.

- [disko](https://github.com/nix-community/disko): declarative partitioning
  and formatting, driven from a Nix expression.
- [nixos-anywhere](https://github.com/nix-community/nixos-anywhere): install
  NixOS over SSH onto a running Linux system.
- [nixos-generators](https://github.com/nix-community/nixos-generators): turn
  a configuration into an ISO, a disk image or a cloud image.
- [nixos-images](https://github.com/nix-community/nixos-images): prebuilt
  images for common platforms.
- [nixos-hardware](https://github.com/NixOS/nixos-hardware): per-machine
  quirks and kernel options.
- [impermanence](https://github.com/nix-community/impermanence): keep
  selected state across a rollback while the root filesystem resets.
- [sops-nix](https://github.com/Mic92/sops-nix): secrets decrypted at
  activation. This repository already uses it.
- [colmena](https://github.com/zhaofengli/colmena) and
  [deploy-rs](https://github.com/serokell/deploy-rs): deploy to several hosts
  from one flake.
- [microvm.nix](https://github.com/microvm-nix/microvm.nix): NixOS virtual
  machines with a small footprint.

Testing and CI:

- [NixOS tests](https://nixos.org/manual/nixos/stable/#sec-nixos-tests): the
  test driver, `runTest`, and the `nixosTests` attribute set.
- [Integration testing with virtual machines](https://nix.dev/tutorials/nixos/integration-testing-using-virtual-machines):
  a worked example of a two-machine test.
- [GitHub Actions recipe](https://nix.dev/guides/recipes/continuous-integration-github-actions):
  install Nix, use a binary cache and run `nix flake check`.
- [Binary cache setup](https://nix.dev/tutorials/nixos/binary-cache-setup):
  substituters and signing keys.
- [NixOS containers](https://nixos.org/manual/nixos/stable/#ch-containers):
  lightweight systemd-nspawn containers declared in the same configuration.

---

## Reference shelf

Official documentation:

| Resource | Use it for |
| :--- | :--- |
| [nix.dev](https://nix.dev/) | Tutorials and the recommended reading list. Start here. |
| [Nix manual](https://nix.dev/manual/nix/latest/) | Language, CLI, store and configuration reference. |
| [NixOS manual](https://nixos.org/manual/nixos/stable/) | Installation, services and options. |
| [Nixpkgs manual](https://nixos.org/manual/nixpkgs/stable/) | `stdenv`, fetchers, language builders and `lib`. |
| [NixOS Wiki](https://wiki.nixos.org/) | Community recipes, hardware notes and migration guides. |
| [nix.dev recommended reading](https://nix.dev/recommended-reading) | The documentation team's own list, including talks and books. |

Search and inspection:

| Resource | Use it for |
| :--- | :--- |
| [Package search](https://search.nixos.org/packages) | Find a package name and version. |
| [Option search](https://search.nixos.org/options) | Find a NixOS option, its type and default. |
| [MyNixOS](https://mynixos.com/) | Packages, NixOS options and Home Manager options together. |
| [Noogle](https://noogle.dev/) | Search `lib.*` and `builtins.*` by name or type. |
| [Home Manager options](https://home-manager-options.extranix.com/) | Home Manager option search, if you use it elsewhere. |
| [Nix 1p](https://github.com/tazjin/nix-1p) | One page language reference. |

Ecosystem documentation:

| Resource | Use it for |
| :--- | :--- |
| [flake-parts](https://flake.parts/) | The `perSystem` and module style used here. |
| [import-tree](https://github.com/vic/import-tree) | Automatic module discovery. |
| [Home Manager manual](https://nix-community.github.io/home-manager/) | Per-user configuration, if you add it. |
| [Hjem](https://github.com/feel-co/hjem) | The module-native user file manager this repository already uses. |
| [nix-darwin](https://github.com/LnL7/nix-darwin) | NixOS-style configuration for macOS. |
| [devenv](https://devenv.sh/) | An alternative to the `shell.nix` pattern. This repository uses plain `shell.nix` files instead. |
| [nix-direnv](https://github.com/nix-community/nix-direnv) | Cached, automatic `nix develop` on directory entry. |

---

## Watch and read

Talks and series are better than scattered posts for the mental model,
because you see the reasoning as well as the syntax.

- [NixCon](https://www.youtube.com/@NixCon): the annual conference talks.
  Start with the beginner talks, then the internals ones when you want depth.
- [NixOS Foundation playlists](https://www.youtube.com/@NixOS-Foundation/playlists):
  talks and community updates.
- [Nixology](https://www.youtube.com/playlist?list=PLRGI9KQ3_HP_OFRG6R-p4iFgMSK1t5BHs):
  a short, practical series from Tweag.
- [The Nix Hour](https://www.youtube.com/playlist?list=PLyzwHTVJlRc8yjlx4VR4LU5A5O44og9in):
  Silvan Mosberger works through real questions in the REPL. Excellent for
  the module system and nixpkgs idioms.
- [Nixpkgs walkthroughs](https://www.youtube.com/@jonringer117/videos):
  packaging and nixpkgs review from a long-time contributor.
- [Nix language overview](https://www.youtube.com/watch?v=eCapIx9heBw&list=PL-saUBvIJzOkjAw_vOac75v-x6EzNzZq-&index=5)
  and [Reading the Nix language](https://youtu.be/61MuMY9XFNo): two short
  talks that make unfamiliar syntax readable.
- [NixOS and Flakes](https://nixos-and-flakes.thiscute.world/): a free,
  beginner-oriented book. Useful for the flake workflow, but it is not the
  official manual.
- [NixOS in Production](https://leanpub.com/nixos-in-production): a paid book
  on operating NixOS, aimed at people who already know the basics.

---

## Community

- [Discourse](https://discourse.nixos.org/): the main forum. Search before
  asking; most error messages have a thread.
- [Matrix](https://matrix.to/#/#nix:nixos.org): real-time help and
  development channels.
- [NixOS community](https://nixos.org/community/): teams, events and ways to
  contribute.
- [NixOS blog](https://nixos.org/blog/): release notes and project news.
- [NixOS Weekly](https://weekly.nixos.org/): a digest of posts, tools and
  discussions.
- [awesome-nix](https://github.com/nix-community/awesome-nix): a curated index
  of tools, tutorials and configurations. Use it when you need a tool for a
  specific job.
- [Documentation team](https://nixos.org/community/teams/documentation): where
  the official guides are maintained.

---

## Exercises in this repository

These are ordered by difficulty. None of them switch the running system.

1. **Load the flake.** Run `nix repl`, then `:lf .`. Print the hostname and
   the system derivation path for `desktop`.
2. **Find an option.** Pick `features.nvidia.enable`. Print its declarations,
   definitions and type. Explain which file sets it and which file declares
   it.
3. **List the feature surface.** Run the `jq` recipe in Stage 3 and count the
   options under `features`.
4. **Inspect a closure.** Run `nix path-info -rSh` on the desktop system and
   find the five largest paths. Then open the same attribute in `nix-tree`.
5. **Change a shell.** Add `jq` to `templates/nix/shell.nix`, run
   `nix develop ~/NixConfig#nix`, and confirm it is on `PATH`. Revert the
   change afterwards.
6. **Write a package.** Build the `greet.nix` example. Then add a second
   script that takes an argument and passes it through.
7. **Override a package.** In the REPL, load
   `nixpkgs#legacyPackages.x86_64-linux` and use `overrideAttrs` on a small
   package to change its `pname`. Confirm the new name without building it.
8. **Trace a rebuild.** Run `nix store diff-closures` between two system
   generations and find one package that changed version.
9. **Add a feature.** Create
   `modules/features/system/example.nix` with an `options.features.example.enable`
   option and a harmless `config = lib.mkIf cfg.enable { ... }`. Enable it in
   one host, run `./build.sh test`, then remove it.
10. **Read a real module.** Read `hosts/default.nix` and `flake.nix` together.
    Follow how a directory under `hosts/` becomes a `nixosConfiguration`.

---

## Common traps

| Symptom | Cause | Fix |
| :--- | :--- | :--- |
| `file 'nixpkgs' was not found in the Nix search path` | `NIX_PATH` is not set, because this repository is flake-only | Use `nixpkgs#...` or `builtins.getFlake "nixpkgs"` |
| `hash mismatch in fixed-output derivation` | The source changed or the hash is stale | Copy the `got:` value into `hash` |
| `lib.fakeHash` still in the file | A placeholder was committed | Replace it with the real hash after the first failed build |
| `infinite recursion encountered` | A module reads a `config` value that depends on the same definition | Move the value to `let`, use `mkIf`, or check for a self-reference |
| An option has the wrong value | Several modules define it at different priorities | Inspect `.definitions`, then use `mkDefault`, `mkForce` or a narrower `mkIf` |
| A new file is not found by the flake | Flakes only see tracked files in a Git repository | `git add` the file before evaluating |
| A rebuild takes far longer than expected | An input moved, a cache is missing, or an override disabled substitution | Check `nix flake metadata` and the build log before assuming a rebuild is normal |
| `nix flake update` changed everything | It updates every input by default | Update one input at a time, or accept the full update deliberately |
| A package is unfree | `allowUnfree` is not set for that evaluation | This repository sets `allowUnfree` in `lib.nixpkgsConfig` and exports `NIXPKGS_ALLOW_UNFREE` for impure commands |
| `nix-shell` and `nix develop` disagree | One reads `shell.nix`, the other reads `devShells` | This repository keeps them in sync; see the [development shells guide](dev-shells.md) |
| A `stateVersion` bump looks harmless | It controls data migrations, not the package version | Do not bump it without reading the release notes |

---

## Adjacent languages in this repository

Most of the configuration is Nix, but day-to-day editing also touches:

| Language | Where | Reference |
| :--- | :--- | :--- |
| Bash | `build.sh`, `install.sh`, wrappers and activation scripts | [Bash Guide](https://mywiki.wooledge.org/BashGuide) and the [Bash manual](https://www.gnu.org/software/bash/manual/bash.html) |
| Lua | `modules/features/nvim-src/` | [Lua 5.4 manual](https://www.lua.org/manual/5.4/) and the [Neovim guide](neovim.md) |
| QML | `modules/features/desktop-env/quickshell/` | [QML applications](https://doc.qt.io/qt-6/qmlapplications.html) and the [Quickshell guide](quickshell.md) |
| Python | `modules/packages/dev-init/` | [Python tutorial](https://docs.python.org/3/tutorial/) |

When a wrapper or module mixes two languages, keep the Nix part declarative
and push the imperative logic into the script it calls. The failure messages
are easier to read, and the Nix evaluation stays lazy.

---

## Where this repository applies each idea

| Idea | File or command | Guide |
| :--- | :--- | :--- |
| Flake inputs and outputs | `flake.nix`, `flake.lock` | this page |
| Dendritic module tree | `flake.nix` (`import-tree ./modules`) | this page |
| Host configuration | `hosts/<host>/configuration.nix` | this page |
| Feature modules and options | `modules/features/` | this page |
| Custom packages | `modules/packages/` | this page |
| Development shells | `templates/<language>/shell.nix` | [dev-shells.md](dev-shells.md) |
| Rebuild and rollback | `build.sh`, `nh`, `nixos-rebuild` | this page and the README |
| Formatting and linting | `modules/core/formatting.nix`, `treefmt` | [dev-shells.md](dev-shells.md) |
| Secrets | `sops-nix` input, `.sops.yaml`, `secrets/` | [`secrets/README.md`](../../secrets/README.md) |
| Remote access and sync | Tailscale, Syncthing | [networking-sync.md](networking-sync.md) |

---

## Further reading in this wiki

- [Development Shells](dev-shells.md): how `shell.nix`, `flake.nix` and
  `dev-init` fit together in practice.
- [Declarative Neovim](neovim.md): a large Lua configuration driven from Nix.
- [Quickshell](quickshell.md): QML and Nix in the same module tree.
- [Jujutsu](jujutsu.md): the version control workflow used with this
  repository.
- [Wiki index](index.md): the rest of the feature guides.
