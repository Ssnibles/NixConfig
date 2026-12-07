# Project checks that are not covered by treefmt.
_: {
  perSystem =
    {
      config,
      lib,
      pkgs,
      self',
      ...
    }:
    let
      templates = import ./_template-dirs.nix { inherit lib; };
      templateNames = templates.names;

      # A stand-in NixConfig flake for the check. It exposes the real
      # templates without pulling in the repository's inputs, so the check runs
      # offline.
      fakeFlake = pkgs.writeText "dev-init-config-flake.nix" ''
        {
          outputs = { self }:
            {
              templates = {
                ${lib.concatStringsSep "\n" (
                  map (name: ''
                    "${name}" = { path = ./templates + "/${name}"; };
                  '') templateNames
                )}
              };
            };
        }
      '';

      shellsJson = "${self'.packages.dev-init}/share/dev-init/shells.json";
    in
    {
      checks =
        # Build every shell, so a toolchain that stops evaluating or stops
        # building fails the flake check.
        (lib.mapAttrs' (name: shell: lib.nameValuePair "devshell-${name}" shell) config.devShells) // {
          # Scaffold every template and parse the result, so a broken template
          # fails the flake check without needing network access.
          dev-init =
            pkgs.runCommand "dev-init-check"
              {
                nativeBuildInputs = [
                  self'.packages.dev-init
                  pkgs.git
                  pkgs.jq
                  pkgs.nix
                ];
              }
              ''
                set -euo pipefail
                work=$(mktemp -d)
                export HOME=$work
                # nix is only here to copy templates and parse the result.
                export DEV_INIT_SKIP_LOCK=1
                export NIX_CONFIG="experimental-features = nix-command flakes"

                config=$work/config
                mkdir -p "$config/templates"
                cp -a ${templates.root}/. "$config/templates/"
                cp ${fakeFlake} "$config/flake.nix"

                dev-init --list >/dev/null

                for name in $(jq -r 'keys[]' ${shellsJson}); do
                  dev-init "$work/$name" -l "$name" --config "$config" >/dev/null
                  test -f "$work/$name/flake.nix"
                  test -f "$work/$name/shell.nix"
                  test -f "$work/$name/.envrc"
                  grep -qxF "use flake" "$work/$name/.envrc"
                  nix-instantiate --parse "$work/$name/flake.nix" >/dev/null
                  nix-instantiate --parse "$work/$name/shell.nix" >/dev/null

                  # --git creates a repository.
                  dev-init "$work/git-$name" -l "$name" --config "$config" --git >/dev/null
                  test -d "$work/git-$name/.git"
                done

                touch $out
              '';
        };
    };
}
