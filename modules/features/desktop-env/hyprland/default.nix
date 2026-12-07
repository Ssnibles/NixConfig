_: {
  flake.nixosModules.shared =
    {
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.hyprland;
      inherit (config.theme.colours)
        bg
        bgRaised
        bgSubtle
        border
        fg
        fgMid
        fgDim
        accent
        teal
        purple
        green
        yellow
        red
        orange
        ;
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
              text = ''
                local M = {}

                M.bg = "${bg}"
                M.bgRaised = "${bgRaised}"
                M.bgSubtle = "${bgSubtle}"
                M.border = "${border}"
                M.fg = "${fg}"
                M.fgMid = "${fgMid}"
                M.fgDim = "${fgDim}"
                M.accent = "${accent}"
                M.teal = "${teal}"
                M.purple = "${purple}"
                M.green = "${green}"
                M.yellow = "${yellow}"
                M.red = "${red}"
                M.orange = "${orange}"
                M.accent_hash = "#${accent}"
                M.border_hash = "#${border}"
                M.isDesktop = ${if config.nixos.hostRole == "desktop" then "true" else "false"}
                M.isLaptop = ${if config.nixos.hostRole == "laptop" then "true" else "false"}
                M.wallpaper = "~/Pictures/wallpaper"
                M.special_workspace = "special"

                return M
              '';
            };
          };
        };
      };
    };
}
