_: {
  flake.nixosModules.shared =
    {
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.hyprland;
      render = import ./_render.nix;
      generatedLua = render {
        inherit lib;
        colours = config.theme.colours;
        inherit (config.nixos) hostRole;
      };
    in
    {
      options.features.hyprland.enable = lib.mkEnableOption "the Hyprland Wayland compositor";

      config = lib.mkIf cfg.enable {
        wallpaperDestinations = [ "Pictures/wallpaper" ];
        programs.hyprland.enable = true;

        programs.seahorse.enable = true;

        # programs.hyprland adds the Hyprland and GTK portals. Only the
        # desktop mapping is needed here.
        xdg.portal.config.hyprland = {
          default = [
            "hyprland"
            "gtk"
          ];
          "org.freedesktop.impl.portal.ScreenCast" = "hyprland";
          "org.freedesktop.impl.portal.Screenshot" = "hyprland";
        };

        # The Hyprland config is a live link into the checkout, so edits apply
        # at once. Hjem only manages generated.lua in the same directory.
        nixos.liveLinks.hyprlandConfig = {
          source = "${config.nixos.configRepo}/modules/features/desktop-env/hyprland/hyprland.lua";
          target = ".config/hypr/hyprland.lua";
        };

        hjem.users."${config.username}" = {
          files = {
            ".config/hypr/generated.lua" = {
              text = generatedLua;
            };
          };
        };
      };
    };
}
