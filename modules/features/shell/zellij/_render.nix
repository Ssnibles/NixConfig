# Renders the Zellij KDL files in this directory.
#
# The templates are plain KDL with `@name@` placeholders, so they can be read,
# diffed and checked by Zellij itself without untangling Nix string escapes.
{
  c,
  home,
  zellijBin,
  fishBin,
  zjbar,
  zjcmd,
  yaziBin,
  setsidBin,
  wlCopy,
}:
let
  tokens = {
    bg = c.bg;
    bg_subtle = c.bgSubtle;
    fg = c.fg;
    fg_mid = c.fgMid;
    fg_dim = c.fgDim;
    accent = c.accent;
    red = c.red;
    orange = c.orange;
    yellow = c.yellow;
    green = c.green;
    teal = c.teal;
    purple = c.purple;

    zjbar = zjbar;
    zjcmd = zjcmd;
    home = home;
    zellij_bin = zellijBin;
    fish_bin = fishBin;
    yazi_bin = yaziBin;
    setsid_bin = setsidBin;
    wl_copy = wlCopy;
  };

  names = builtins.attrNames tokens;

  render =
    file:
    builtins.replaceStrings (map (name: "@${name}@") names) (map (name: tokens.${name}) names) (
      builtins.readFile file
    );
in
{
  config = render ./config.kdl;
  keybinds = render ./keybinds.kdl;
  theme = render ./theme.kdl;
  layout = render ./layout.kdl;
}
