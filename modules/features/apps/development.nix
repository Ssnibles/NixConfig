# Development tools.
# Language toolchains live in templates/<name>/shell.nix so projects own their
# versions and extras. Only tools used across many projects, or directly on the
# host outside a project, are installed globally here.
{
  self,
  ...
}:
{
  flake.nixosModules.shared =
    { pkgs, ... }:
    {
      config = {
        environment.systemPackages = with pkgs; [
          # Cross-project tools: a general Python runtime, document tooling,
          # and the Nix formatters and linters used everywhere.
          python3
          uv
          typst

          nil
          nixfmt
          statix
          deadnix

          # Version control and anything else that is not tied to one project.
          jujutsu
          jjui
          rclone
          fuse
          sshpass
          sqlite
          self.packages.${pkgs.stdenv.hostPlatform.system}.plsfail
          antigravity-cli
        ];
      };
    };
}
