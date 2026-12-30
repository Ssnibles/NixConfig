# Renders the Zellij KDL files in this directory.
#
# The templates are plain KDL with `@name@` placeholders, so they can be read,
# diffed and checked by Zellij itself without untangling Nix string escapes.
{
  templateValues,
  home,
  fishBin,
  zjbar,
  zjcmd,
  wlCopy,
}:
let
  tokens = templateValues // {
    "@zjbar@" = zjbar;
    "@zjcmd@" = zjcmd;
    "@home@" = home;
    "@fish_bin@" = fishBin;
    "@wl_copy@" = wlCopy;
  };

  render =
    file:
    builtins.replaceStrings (builtins.attrNames tokens) (builtins.attrValues tokens) (
      builtins.readFile file
    );
in
{
  config = render ./config.kdl;
  keybinds = render ./keybinds.kdl;
  theme = render ./theme.kdl;
  layout = render ./layout.kdl;
}
