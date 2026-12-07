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

      inherit (config.theme.colours)
        bg
        bgSubtle
        fg
        fgDim
        accent
        teal
        purple
        green
        yellow
        red
        orange
        ;

      kittyConfig = ''
        # One shared process keeps the GPU sprite cache warm across windows.
        allow_remote_control socket-only

        # Font.
        font_family ${cfg.fontFamily}
        font_size ${toString cfg.fontSize}

        # Padding.
        window_padding_width 10 10

        # Cursor.
        cursor_shape block
        cursor_blink_interval 0

        # Window behaviour.
        confirm_os_window_close 0
        hide_window_decorations yes

        # Scrollback and limits.
        scrollback_lines 2000
        max_image_bytes 16777216

        # Do not keep a second pager history buffer.
        scrollback_pager_history_size 0

        enable_audio_bell no
        canvas_max_size 4096
        sync_to_monitor yes
        enabled_layouts stack
        map ctrl+shift+enter no_op
        map ctrl+shift+t no_op

        # kitty_mod is ctrl+shift, so kitty's own scrollback and layout bindings
        # otherwise swallow the Neovim split resize keys. A map with no action
        # unmaps the default and passes the key to the program.
        map ctrl+shift+h
        map ctrl+shift+j
        map ctrl+shift+k
        map ctrl+shift+l

        # Colours.
        background #${bg}
        foreground #${fg}
        selection_background #${accent}
        selection_foreground #${bg}
        cursor #${fg}

        # ANSI palette.
        color0  #${bgSubtle}
        color1  #${red}
        color2  #${green}
        color3  #${yellow}
        color4  #${accent}
        color5  #${purple}
        color6  #${teal}
        color7  #${fg}
        color8  #${fgDim}
        color9  #${orange}
        color10 #${green}
        color11 #${yellow}
        color12 #${accent}
        color13 #${purple}
        color14 #${teal}
        color15 #${fg}

        ${cfg.extraConfig}
      '';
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
          description = "Set Kitty as the default terminal in features.default-apps.terminal.";
        };

        fontFamily = lib.mkOption {
          type = lib.types.str;
          default = "Maple Mono NR NF";
          description = "Monospace font family name (same Maple Mono as Ghostty).";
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
            clobber = true;
            text = kittyConfig;
          };
        };

        features.default-apps.terminal = lib.mkIf cfg.defaultTerminal (lib.mkDefault "kitty");
      };
    };
}
