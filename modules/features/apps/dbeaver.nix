# DBeaver SQL client. Off by default because dbeaver-bin is a large build.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.dbeaver;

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
      options.features.dbeaver.enable = lib.mkEnableOption "the DBeaver SQL client";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [ dbeaver ];
      };
    };
}
