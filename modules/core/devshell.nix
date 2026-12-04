# Developer shell for this repository.
_: {
  perSystem =
    {
      config,
      pkgs,
      self',
      ...
    }:
    {
      devenv.shells.default = {
        name = "NixConfig Developer Shell";

        # devenv needs a writable project root. The flake path (../..) is a
        # read-only store copy when evaluated, so use the checkout that invoked
        # nix develop. Fall back to the usual path when PWD is empty.
        # devenv needs a writable project root. The flake path (../..) is a
        # read-only store copy when evaluated, and pure evaluation has no HOME
        # or PWD. Use the checkout that invoked nix develop, with the known
        # checkout path as the pure-evaluation fallback.
        devenv.root = if builtins.getEnv "PWD" != "" then builtins.getEnv "PWD" else "/home/josh/NixConfig";

        packages = with pkgs; [
          deadnix
          fish
          nil
          nixfmt
          pkg-config
          statix
          config.treefmt.build.wrapper
          self'.packages.boilerplate
          self'.packages.dev-init
        ];

        languages.nix.enable = true;
        languages.rust.enable = true;

        enterShell = ''
          ${config.pre-commit.shellHook}
          if [ -z "$FISH_INIT" ] && [ -x "$(command -v fish)" ]; then
            export FISH_INIT=1
            exec fish
          fi
        '';
      };
    };
}
