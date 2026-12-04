# Formatting and local commit hooks.
# Treefmt is the single entry point for formatting. The pre-commit hook runs
# the same wrapper on staged files, so local commits get the same checks as
# `nix flake check` without needing CI.
_: {
  perSystem = _: {
    treefmt = {
      projectRootFile = "flake.nix";

      settings.excludes = [
        "hosts/*/_hardware-generated.nix"
        "hosts/*/_installer-options.nix"
        ".devenv/**"
        ".git/**"
        ".jj/**"
        ".venv/**"
        "result/**"
      ];

      programs = {
        nixfmt.enable = true;
        deadnix.enable = true;
        statix.enable = true;
        stylua.enable = true;
        black.enable = true;
        shfmt = {
          enable = true;
          indent_size = 2;
          simplify = true;
        };
      };
    };

    pre-commit.settings.hooks.treefmt.enable = true;
  };
}
