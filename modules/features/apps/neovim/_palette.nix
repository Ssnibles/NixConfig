# Renders the generated Neovim palette file.
{ colours, isDark }:
let
  c = colours;
in
''
  -- Generated from config.theme.colours in modules/features/apps/neovim.nix.
  return {
    isDark = ${if isDark then "true" else "false"},
    bg = "#${c.bg}",
    fg = "#${c.fg}",
    comment = "#${c.fgDim}",
    bgSubtle = "#${c.bgSubtle}",
    border = "#${c.border}",
    blue = "#${c.accent}",
    purple = "#${c.purple}",
    green = "#${c.green}",
    red = "#${c.red}",
    yellow = "#${c.yellow}",
    cyan = "#${c.teal}",
    orange = "#${c.orange}",
  }
''
