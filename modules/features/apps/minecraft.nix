# Minecraft. Hosts that want it enable features.minecraft.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.minecraft;
    in
    {
      options.features.minecraft.enable = lib.mkEnableOption "Minecraft through PrismLauncher";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [
          # PrismLauncher fetches its own runtimes. A JDK is still useful for
          # server jars and manual launches.
          pkgs.prismlauncher
          pkgs.temurin-bin-21
        ];
      };
    };
}
