# Project checks that are not covered by treefmt.
_: {
  perSystem =
    {
      pkgs,
      self',
      ...
    }:
    {
      checks = {
        dev-init =
          pkgs.runCommand "dev-init-check"
            {
              nativeBuildInputs = [
                self'.packages.dev-init
                pkgs.devenv
                pkgs.nix
              ];
            }
            ''
              set -euo pipefail
              export HOME=$(mktemp -d)
              export XDG_CACHE_HOME=$HOME/.cache
              export XDG_CONFIG_HOME=$HOME/.config
              export XDG_DATA_HOME=$HOME/.local/share
              work=$(mktemp -d)
              for language in python rust go web c; do
                dev-init "$work/$language" -l "$language" >/dev/null
                nix-instantiate --parse "$work/$language/devenv.nix" >/dev/null
              done
              touch $out
            '';
      };
    };
}
