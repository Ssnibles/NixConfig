# Pure Hyprland generated palette rendering.
{ colours, hostRole }:
let
  inherit (colours)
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
''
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
  M.isDesktop = ${if hostRole == "desktop" then "true" else "false"}
  M.isLaptop = ${if hostRole == "laptop" then "true" else "false"}
  M.special_workspace = "special"

  return M
''
