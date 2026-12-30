# Colour palettes.
# Active schemes feed config.theme.colours and the themed modules.
{ lib, ... }:
let
  palette = import ./_palette.nix { inherit lib; };
in
{
  flake.nixosModules.shared =
    { config, ... }:
    {
      options.theme.active = lib.mkOption {
        type = lib.types.str;
        default = "vague";
        description = "Active colour palette scheme name defined in theme.schemes.";
      };

      options.theme.schemes = lib.mkOption {
        type = lib.types.attrsOf palette.schemeType;
        default = palette.schemes;
        description = ''
          Colour palettes keyed by scheme name. Each scheme defines variant as
          dark or light, a wallpaper filename and every palette token as six
          hex digits without a leading #.
        '';
      };

      options.theme.variant = lib.mkOption {
        type = lib.types.enum [
          "dark"
          "light"
        ];
        default =
          if builtins.hasAttr config.theme.active config.theme.schemes then
            config.theme.schemes.${config.theme.active}.variant
          else
            throw "theme.active \"${config.theme.active}\" is not defined in theme.schemes";
        description = "Whether the active palette is dark or light.";
      };

      options.theme.wallpaper = lib.mkOption {
        type = lib.types.enum palette.wallpaperNames;
        default =
          if builtins.hasAttr config.theme.active config.theme.schemes then
            config.theme.schemes.${config.theme.active}.wallpaper
          else
            throw "theme.active \"${config.theme.active}\" is not defined in theme.schemes";
        description = "Wallpaper filename for the active palette. Set the top-level `wallpaper` option to override it.";
      };

      options.theme.colours = lib.mkOption {
        type = palette.coloursType;
        default =
          if builtins.hasAttr config.theme.active config.theme.schemes then
            lib.removeAttrs config.theme.schemes.${config.theme.active} [
              "variant"
              "wallpaper"
            ]
          else
            throw "theme.active \"${config.theme.active}\" is not defined in theme.schemes";
        description = "Active palette tokens as six hex digits without a leading #.";
      };
    };
}
