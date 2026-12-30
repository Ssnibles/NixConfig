# Default applications and MIME types.
_: {
  flake.nixosModules.shared =
    {
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.defaultApps;
      defaults = import ./_default-apps.nix { inherit lib; };
      allDefaultApplications = defaults.defaultApplications {
        inherit (cfg)
          browser
          editor
          fileManager
          extraAssociations
          ;
      };
    in
    {
      options.features.defaultApps = {
        enable = lib.mkEnableOption "centralised default applications and MIME associations";

        browser = lib.mkOption {
          type = lib.types.enum [
            "firefox"
            "helium"
            "none"
          ];
          default = "none";
          defaultText = lib.literalMD "Derived from `config.features.helium` and `config.features.firefox`";
          description = "Active default web browser.";
        };

        terminal = lib.mkOption {
          type = lib.types.str;
          default = "kitty";
          description = "Default terminal emulator executable.";
        };

        editor = lib.mkOption {
          type = lib.types.str;
          default = "nvim";
          description = "Default text editor executable.";
        };

        fileManager = lib.mkOption {
          type = lib.types.str;
          default = "thunar.desktop";
          description = "Default file manager desktop entry for directory MIME handling.";
        };

        extraAssociations = lib.mkOption {
          type = lib.types.attrsOf (lib.types.listOf lib.types.str);
          default = { };
          example = lib.literalExpression ''
            {
              "inode/directory" = [ "thunar.desktop" ];
            }
          '';
          description = "Additional custom MIME associations merged into default applications.";
        };
      };

      config = lib.mkIf cfg.enable {
        features.defaultApps.browser = lib.mkDefault (defaults.chooseBrowser config.features);
        # Session variables.
        environment.sessionVariables = lib.mkMerge [
          {
            EDITOR = cfg.editor;
            VISUAL = cfg.editor;
            TERMINAL = cfg.terminal;
          }
          (lib.mkIf (cfg.browser != "none") {
            BROWSER = cfg.browser;
            DEFAULT_BROWSER = cfg.browser;
          })
        ];

        # Do not set xdg.portal.xdgOpenUsePortal. It sends xdg-open through the
        # portal, which shows a chooser instead of the configured mimeapps.list.

        # System level defaults in /etc/xdg/mimeapps.list.
        xdg.mime = {
          enable = true;
          defaultApplications = allDefaultApplications;
        };

        # User defaults in ~/.config/mimeapps.list.
        hjem.users."${config.username}".xdg.mime-apps.default-applications = allDefaultApplications;
      };
    };
}
