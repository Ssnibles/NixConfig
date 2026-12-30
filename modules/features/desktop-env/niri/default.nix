# Niri compositor.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.niri;

      render = import ./_render.nix { colours = config.theme.colours; };
    in
    {
      options.features.niri.enable = lib.mkEnableOption "the Niri Wayland compositor";

      config = lib.mkIf cfg.enable {
        wallpaperDestinations = [ "Pictures/wallpaper" ];
        programs.niri.enable = true;

        environment.systemPackages = with pkgs; [
          xwayland-satellite
        ];

        nixos.liveLinks.niriConfig = {
          source = "${config.nixos.configRepo}/modules/features/desktop-env/niri/config.kdl";
          target = ".config/niri/config.kdl";
        };

        hjem.users."${config.username}".files = {
          ".config/niri/theme.kdl".text = render;
        };
      };
    };
}
