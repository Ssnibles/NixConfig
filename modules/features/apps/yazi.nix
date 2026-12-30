# Yazi file manager.
# The theme is generated from the active palette so it follows the desktop
# when the scheme changes.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      template = import ../../core/_template.nix { inherit lib; };
      subst =
        file:
        template.substitute {
          replacements = config.theme.templateValues;
          inherit file;
        };
    in
    {
      config = {
        environment.systemPackages = [ pkgs.yazi ];

        hjem.users."${config.username}".files = {
          ".config/yazi/yazi.toml".text = builtins.readFile ./yazi/yazi.toml;
          ".config/yazi/keymap.toml".text = builtins.readFile ./yazi/keymap.toml;
          ".config/yazi/theme.toml".text = subst ./yazi/theme.toml.in;
        };
      };
    };
}
