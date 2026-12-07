# Development tools.
# Neovim is configured in apps/neovim.nix. Compilers and language toolchains
# are not installed system-wide: they live in the shell.nix files under
# templates/, so the binaries are not on every host's PATH.
{
  self,
  ...
}:
{
  flake.nixosModules.shared =
    {
      pkgs,
      config,
      ...
    }:
    let
      # DBeaver's embedded browser is WebKitGTK, which crashes on NVIDIA's
      # explicit sync. Wrap it so the workaround stays off the session.
      dbeaver =
        if config.features.nvidia.enable then
          pkgs.symlinkJoin {
            name = "dbeaver-webkit";
            paths = [ pkgs.dbeaver-bin ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              wrapProgram $out/bin/dbeaver --set __NV_DISABLE_EXPLICIT_SYNC 1
            '';
          }
        else
          pkgs.dbeaver-bin;
    in
    {
      config = {
        environment.systemPackages = with pkgs; [
          dbeaver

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
