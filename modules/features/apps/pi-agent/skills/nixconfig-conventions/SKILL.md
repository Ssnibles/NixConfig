---
name: nixconfig-conventions
description: Project conventions for NixConfig, covering layout, module patterns, naming, design, research and verification. Load for any task in this repository.
---

# NixConfig conventions

NixConfig is a flake-parts NixOS configuration; import-tree loads everything
under `modules/`. The base rules cover British English, comments and prose.
General coding rules live in `programming-conventions`; this skill covers how
work is put together here.

## Research first

Look for prior art before writing. The answer is usually already in nixpkgs, the
upstream flake, or an existing module in this repository.

- Search the repository first: `rg <package or option>`.
- Read the relevant `docs/wiki` page and feature README before changing it.
- Read the implementation, not only the option description. The nixpkgs source
  is at `nix eval --raw --impure --expr 'let f = builtins.getFlake (toString ./.); in f.inputs.nixpkgs.outPath'`.
- Check that an option exists and what it accepts: `nixos-option <path>` or
  `nix eval .#nixosConfigurations.<host>.config.<path>`.
- Look at how nixpkgs, home-manager, hjem or the upstream project solve the
  same problem. Copy the shape, then adapt it to this repository.
- Check the version this flake pins. Upstream documentation may describe a
  release that is not in the lockfile yet.
- Prefer an upstream option or an existing module over a hand-written service,
  file or overlay.
- If two approaches are reasonable, say which you chose and why.

Reading how others do it is not a substitute for checking the source. Confirm
that the pattern applies to the version and context here.

## Layout

| Path | Holds |
| :--- | :--- |
| `flake.nix` | Inputs and flake-parts outputs |
| `hosts/` | One directory per machine; `hosts/default.nix` builds them all |
| `hosts/baseline.nix` | Features every host gets, set with `lib.mkDefault` |
| `modules/core/` | Shared options, helpers, checks, devshells and templates |
| `modules/features/` | One file or directory per feature, grouped by area |
| `modules/packages/` | Packages built from this repository |
| `modules/themes/` | Palette, colour options and template values |
| `templates/` | Language shells and the generic flake |
| `assets/`, `docs/` | Wallpapers, scripts and the wiki |

## Feature modules

A feature owns its options and the config behind them. Keep the same shape:

```nix
_: {
  flake.nixosModules.shared =
    { pkgs, lib, config, ... }:
    let
      cfg = config.features.example;
    in
    {
      options.features.example.enable = lib.mkEnableOption "the example";

      config = lib.mkIf cfg.enable {
        # Packages, services and files this feature needs.
      };
    };
}
```

- Name options under `features.<name>` in camelCase.
- Optional application and service features default to off.
  `hosts/baseline.nix` turns the common set on with `lib.mkDefault`; a host
  overrides it with a plain assignment.
- Core platform modules (system base, user account, secrets, audio, session
  services, fonts, cursors and shell setup) are always enabled and have no
  enable option.
- Put hardware and host-specific settings in the host, not in a shared module.
- Add an option to `modules/core/options.nix` only when it is genuinely global.
- Keep the module in one file until it grows enough to need its own directory.

## Shared helpers

Use these instead of repeating the logic:

- `mkWaylandService` for user services that follow the graphical session.
- `mkDistroboxTool` for launchers that run inside a Distrobox container.
- `self.lib.mkSingleScript` for one-file scripts under `modules/packages/`.
- `theme.templateValues` for `@name@` placeholders in generated config.
- `nixos.liveLinks` for files that should follow the checkout without a rebuild.

Take packages from the flake input when one exists. Do not add a global overlay
for a single package. Keep secrets in sops and never put a token in the store.

## Naming

| Thing | Convention | Example |
| :--- | :--- | :--- |
| Option | camelCase | `features.defaultApps`, `wallpaperDestinations` |
| Local variable | camelCase | `mangoRemote`, `clipboardHistoryScript` |
| File | kebab-case | `default-apps.nix`, `journal-error-notify.nix` |
| Package or command | kebab-case | `ntfy-done`, `qs-screenshot` |
| systemd unit | kebab-case | `check-boot-journal-errors` |
| Environment variable | UPPER_SNAKE_CASE | `NTFY_PI_TOKEN` |
| Host role value | lowercase | `"desktop"`, `"laptop"` |

A name should say what the thing does. Avoid abbreviations unless they are
already used here. Keep third-party names, paths and identifiers exactly as
published.

## Design

- Make the smallest change that solves the problem and keep unrelated code out.
- Let each module own one feature. If two modules need the same value, put it in
  `modules/core/options.nix`.
- Use `lib.mkIf cfg.enable` for optional config, `lib.mkDefault` for baseline
  values, and plain assignments in hosts.
- Prefer an option to a hand-written file or service. Prefer a package from the
  flake inputs to a local build. Prefer a live link to a copy when the file is
  edited in the checkout.
- Keep user files in Hjem, services in systemd, and secrets in sops.
- Do not add a dependency, overlay or input without a reason.
- Delete commented-out config. Version control keeps the history.
- Update the README or wiki when the change makes them wrong.

## Verify

Run the narrowest check that covers the change, then the repository checks:

```bash
nix fmt
nix flake check --no-build
nix eval --raw .#nixosConfigurations.desktop.config.system.build.toplevel.drvPath
nix eval --raw .#nixosConfigurations.laptop.config.system.build.toplevel.drvPath
```

`build.sh` runs a full rebuild and commit; use it when the change affects a
running host. For a skill, run `check-skills.sh` on its directory.
