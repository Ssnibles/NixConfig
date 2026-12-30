# Renders foot.ini and colours.ini from the active palette.
{
  colours,
  isDark,
  home,
  monospace,
}:
let
  c = colours;
  theme = if isDark then "dark" else "light";
in
{
  footIni = ''
    include=${home}/.config/foot/colours.ini
    initial-color-theme=${theme}
    font=${monospace}:size=12
    pad=10x10

    [cursor]
    style=block

    [text-bindings]
    \x1f = Control+BackSpace
  '';

  coloursIni = ''
    [colors-${theme}]
    background=${c.bg}
    foreground=${c.fg}
    selection-foreground=${c.bg}
    selection-background=${c.accent}
    regular0=${c.bgSubtle}
    regular1=${c.red}
    regular2=${c.green}
    regular3=${c.yellow}
    regular4=${c.accent}
    regular5=${c.purple}
    regular6=${c.teal}
    regular7=${c.fg}
    bright0=${c.fgDim}
    bright1=${c.orange}
    bright2=${c.green}
    bright3=${c.yellow}
    bright4=${c.accent}
    bright5=${c.purple}
    bright6=${c.teal}
    bright7=${c.fg}
  '';
}
