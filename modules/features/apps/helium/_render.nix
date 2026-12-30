# Pure Helium theme manifest rendering.
{ lib }:
let
  colour = import ../../../core/_colour.nix { inherit lib; };
in
{
  themeManifest =
    {
      active,
      colours,
      isDark,
    }:
    let
      inherit (colours)
        bg
        bgRaised
        fg
        fgMid
        fgDim
        accent
        ;
      bgRgb = colour.hexToRgb bg;
    in
    builtins.toJSON {
      manifest_version = 3;
      name = "NixConfig ${active}";
      version = "1.0";
      theme = {
        colors = {
          frame = bgRgb;
          frame_inactive = bgRgb;
          frame_incognito = bgRgb;
          frame_incognito_inactive = bgRgb;
          toolbar = bgRgb;
          tab_text = colour.hexToRgb fg;
          tab_background_text = colour.hexToRgb fgMid;
          tab_background_text_inactive = colour.hexToRgb fgDim;
          bookmark_text = colour.hexToRgb fg;
          toolbar_text = colour.hexToRgb fg;
          toolbar_button_icon = colour.hexToRgb fg;
          omnibox_background = colour.hexToRgb bgRaised;
          omnibox_text = colour.hexToRgb fg;
          ntp_background = colour.hexToRgb bg;
          ntp_text = colour.hexToRgb fg;
          ntp_link = colour.hexToRgb accent;
        };
        properties.color_scheme = if isDark then "dark" else "light";
      };
    };
}
