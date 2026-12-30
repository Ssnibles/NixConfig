# Sioyek PDF reader.
# The palette arrives through `theme.templateValues`, but Sioyek wants colours
# as three 0 to 1 floats rather than hex, so the map is converted first.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.sioyek;

      colour = import ../../core/_colour.nix { inherit lib; };
      template = import ../../core/_template.nix { inherit lib; };

      # Templates use @name@ placeholders so the raw config stays in files.
      # Every shared placeholder is a hex colour today, so the whole map is
      # converted in one go; commands and fonts are added beside it.
      replacements = lib.mapAttrs (_: colour.rgbUnit) config.theme.templateValues // {
        "@mono@" = config.theme.fonts.monospace;
        "@wl-copy@" = "${pkgs.wl-clipboard}/bin/wl-copy";
      };

      subst = file: template.substitute { inherit replacements file; };

      # nixpkgs links the Qt Wayland plugin, but Qt still defaults to X11.
      # Selecting Wayland keeps the viewer off XWayland.
      sioyek = pkgs.sioyek.overrideAttrs (old: {
        qtWrapperArgs = (old.qtWrapperArgs or [ ]) ++ [
          "--set"
          "QT_QPA_PLATFORM"
          "wayland"
        ];
      });
    in
    {
      options.features.sioyek.enable = lib.mkEnableOption "the Sioyek PDF reader";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [ sioyek ];

        hjem.users."${config.username}".files = {
          ".config/sioyek/prefs_user.config".text = subst ./sioyek/prefs_user.config.in;
          ".config/sioyek/keys_user.config".text = builtins.readFile ./sioyek/keys_user.config;
        };
      };
    };
}
