# Kitty terminal.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.kitty;

      renderConfig = import ./kitty/_config.nix;
      kittyConfig = renderConfig {
        colours = config.theme.colours;
        inherit (cfg) fontFamily fontSize extraConfig;
      };
    in
    {
      options.features.kitty = {
        enable = lib.mkEnableOption "the Kitty terminal emulator";

        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.kitty;
          defaultText = lib.literalExpression "pkgs.kitty";
          description = "The Kitty package to use.";
        };

        defaultTerminal = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Set Kitty as the default terminal in features.defaultApps.terminal.";
        };

        fontFamily = lib.mkOption {
          type = lib.types.str;
          default = config.theme.fonts.monospace;
          defaultText = lib.literalExpression "config.theme.fonts.monospace";
          description = "Monospace font family name.";
        };

        fontSize = lib.mkOption {
          type = lib.types.ints.positive;
          default = 12;
          description = "Terminal font size in points.";
        };

        extraConfig = lib.mkOption {
          type = lib.types.lines;
          default = "";
          example = ''
            repaint_delay 8
            input_delay 1
          '';
          description = "Additional raw configuration lines appended to Kitty config.";
        };
      };

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [
          cfg.package

          # GIO launches Terminal=true entries through xdg-terminal-exec. Without
          # it, opening a text file from Thunar or another GTK app does nothing.
          pkgs.xdg-terminal-exec
        ];

        hjem.users."${config.username}".files = {
          ".config/kitty/kitty.conf" = {
            text = kittyConfig;
          };
        };

        features.defaultApps.terminal = lib.mkIf cfg.defaultTerminal (lib.mkDefault "kitty");
      };
    };
}
