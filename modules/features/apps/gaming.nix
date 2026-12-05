# Gaming stack. Hosts with a GPU and a controller enable features.gaming.
{ self, ... }:
{
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.gaming;
      home = config.users.users.${config.username}.home;
    in
    {
      options.features.gaming.enable = lib.mkEnableOption "Steam, gamemode and controller support";

      config = lib.mkIf cfg.enable {
        # Steam and its 32-bit titles need the 32-bit graphics and ALSA stack.
        hardware.graphics.enable32Bit = true;
        services.pipewire.alsa.support32Bit = true;

        programs.steam = {
          enable = true;
          # nixpkgs carries the wrapper: Millennium's libraries plus the
          # libXtst.so.6 bootstrap link that Steam loads at startup.
          package = pkgs.steamWithMillennium;
          gamescopeSession.enable = true;
          remotePlay.openFirewall = true;
        };
        programs.gamemode.enable = true;

        # DualSense controller support.
        boot.kernelModules = [ "hid-playstation" ];
        hardware.steam-hardware.enable = true;

        environment.systemPackages = with pkgs; [
          mangohud
          dualsensectl
          via
          vintagestory
          self.packages.${pkgs.stdenv.hostPlatform.system}.dualsense-pair
        ];

        environment.sessionVariables = {
          STEAM_EXTRA_COMPAT_TOOLS_PATH = "${home}/.steam/root/compatibilitytools.d";
        };
      };
    };
}
