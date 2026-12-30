# Cursor theme.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cursorTheme = "Bibata-Modern-Ice";
      cursorSize = 24;

      gtkSettings = ''
        [Settings]
        gtk-cursor-theme-name=${cursorTheme}
        gtk-cursor-theme-size=${toString cursorSize}
        gtk-xft-dpi=98304
        gtk-application-prefer-dark-theme=${if config.theme.variant == "dark" then "1" else "0"}
      '';

      cursorEnvironment = {
        XCURSOR_THEME = cursorTheme;
        XCURSOR_SIZE = toString cursorSize;
        HYPRCURSOR_THEME = cursorTheme;
        HYPRCURSOR_SIZE = toString cursorSize;
      };
    in
    {
      config = {
        environment.systemPackages = with pkgs; [ bibata-cursors ];

        environment.sessionVariables = cursorEnvironment;

        hjem.users.${config.username} = {
          files =
            # GTK stores the font DPI in 1/1024ths of a DPI. Minimal Wayland
            # compositors do not set gtk-xft-dpi, so WebKitGTK ends up with a
            # negative pixel ratio and breaks its layout. 96 DPI is 98304.
            # The dark preference keeps GTK apps in step with the active theme
            # even when they ignore the portal appearance setting.
            lib.genAttrs
              [
                ".config/gtk-3.0/settings.ini"
                ".config/gtk-4.0/settings.ini"
              ]
              (_: {
                text = gtkSettings;
              })
            // {
              ".config/environment.d/cursor.conf".text =
                lib.concatStringsSep "\n" (lib.mapAttrsToList (name: value: "${name}=${value}") cursorEnvironment)
                + "\n";
            };
        };
      };
    };
}
