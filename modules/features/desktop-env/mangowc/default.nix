# Mango Wayland compositor.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      inputs,
      ...
    }:
    let
      cfg = config.features.mangowc;
      home = config.users.users.${config.username}.home;
      inherit (config.theme.colours)
        accent
        border
        ;

      render = import ./_render.nix {
        inherit pkgs inputs home;
        vicinaeEnabled = config.features.vicinae.enable;
        inherit accent border;
      };
      inherit (render) mangoLocalSession mangoRemote screencastChooser;
    in
    {
      imports = [
        inputs.mangowc.nixosModules.mango
      ];

      options.features.mangowc.enable = lib.mkEnableOption "the MangoWC Wayland compositor";

      options.features.mangowc.local = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          Add a second "Mango Local" login-screen session built from the local
          path input and wrapped to prefer ~/mango/result. The regular "Mango"
          session keeps using the pinned upstream package.
        '';
      };

      config = lib.mkIf cfg.enable {
        wallpaperDestinations = [ "Pictures/wallpaper" ];

        # The upstream mango module enables xdg-desktop-portal-wlr but leaves
        # its settings empty. NixOS always passes its own config file, so the
        # default chooser fails and Vesktop cannot share a screen. Use Vicinae
        # as the chooser. It can pick a monitor or a window.
        xdg.portal.wlr.settings.screencast = {
          chooser_type = "dmenu";
          # Vesktop opens three sessions per share, so cache the choice.
          chooser_cmd = "${screencastChooser}";
        };

        environment.sessionVariables.SDL_VIDEO_DRIVER = "wayland";

        programs.mango.enable = true;

        # The normal Mango session keeps the pinned upstream package.
        programs.mango.package = mangoRemote;

        # Adds mango-local.desktop to the login screen.
        services.displayManager.sessionPackages = lib.mkIf cfg.local [ mangoLocalSession ];

        nixos.liveLinks = {
          mangoConfig = {
            source = "${config.nixos.configRepo}/modules/features/desktop-env/mangowc/config.toml";
            target = ".config/mango/config.toml";
          };
          mangoBinds = {
            source = "${config.nixos.configRepo}/modules/features/desktop-env/mangowc/binds.toml";
            target = ".config/mango/binds.toml";
          };
          mangoVariables = {
            source = "${config.nixos.configRepo}/modules/features/desktop-env/mangowc/variables.toml";
            target = ".config/mango/variables.toml";
          };
        };

        # Mango reads config.conf before config.toml, so old links left by the
        # pre-TOML layout would hide the new file. screenshot.sh is here because
        # the Quickshell overlay replaced it, and its link now dangles. Only
        # remove symlinks; a real file is still the user's own config.
        system.activationScripts.mangoStaleLinks = ''
          for old in config.conf binds.conf colours.conf screenshot.sh; do
            path="${home}/.config/mango/$old"
            if [ -L "$path" ]; then rm -f "$path"; fi
          done
        '';

        hjem.users."${config.username}" = {
          files = {
            ".config/mango/colours.toml" = {
              text = render.coloursToml;
            };
          };
        };
      };
    };
}
