# Pure Hyprland generated palette rendering.
{
  lib,
  colours,
  hostRole,
}:
let
  colourLines = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (name: value: "  M.${name} = \"${value}\"") colours
  );
in
''
    local M = {}

  ${colourLines}
    M.accent_hash = "#${colours.accent}"
    M.border_hash = "#${colours.border}"
    M.isDesktop = ${if hostRole == "desktop" then "true" else "false"}
    M.isLaptop = ${if hostRole == "laptop" then "true" else "false"}
    M.special_workspace = "special"

    return M
''
