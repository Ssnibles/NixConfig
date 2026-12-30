# The repository's development shells.
# Each shell body lives in templates/<name>/shell.nix, the same file a project
# gets from `nix flake init`, so the two cannot drift apart.
{ lib, ... }:
let
  templates = import ./_template-dirs.nix { inherit lib; };
in
{
  perSystem =
    {
      config,
      pkgs,
      self',
      ...
    }:
    let
      shell = name: import (templates.root + "/${name}/shell.nix") { inherit pkgs; };
      parts = map shell templates.names;

      # Take the environment values the template shells set, excluding the
      # derivation metadata that mkShell also stores as string attributes.
      templateEnv = lib.mergeAttrsList (
        map (
          part:
          lib.filterAttrs (
            name: value:
            builtins.isString value
            && !(builtins.elem name [
              "buildPhase"
              "builder"
              "drvPath"
              "name"
              "outPath"
              "outputName"
              "shellHook"
              "system"
              "type"
            ])
          ) part
        ) parts
      );
    in
    {
      config.devShells = lib.genAttrs templates.names shell // {
        default = pkgs.mkShell (
          {
            packages =
              (with pkgs; [
                config.treefmt.build.wrapper
                fish
                pkg-config

                # Wayland build headers for the zellij plugin and the
                # compositor work.
                wayland
                wlroots
                wayland-protocols
                libxkbcommon
                pixman
                libinput
              ])
              ++ [
                self'.packages.boilerplate
                self'.packages.dev-init
              ]
              ++ lib.concatMap (part: part.nativeBuildInputs) parts;

            buildInputs = lib.concatMap (part: part.buildInputs) parts;

            # Fish is only entered for an interactive shell, so `nix develop
            # --command` still runs the command it was given. `DIRENV_IN_ENVRC`
            # stops direnv exec/reload from replacing the loader with a nested
            # fish, which would leave direnv waiting on the shell.
            shellHook = ''
              ${lib.concatStringsSep "\n" (map (part: part.shellHook) parts)}
              ${config.pre-commit.shellHook}
              if [ -z "''${FISH_INIT:-}" ] && [ -z "''${DIRENV_IN_ENVRC:-}" ] && [ -t 1 ] && command -v fish >/dev/null; then
                export FISH_INIT=1
                exec fish
              fi
            '';
          }
          // templateEnv
        );
      };
    };
}
