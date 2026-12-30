# Firefox Developer Edition.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.firefox;
      isDark = config.theme.isDark;

      coloursCss = config.theme.cssVariables;

      render = import ./_render.nix { inherit lib; };

      defaults = import ./_defaults.nix { inherit isDark; };

      # Base preferences plus user settings.
      allSettings = cfg.settings // cfg.extraSettings;

      # Base Sidebery settings plus user settings.
      allSideberySettings = cfg.sideberySettings // cfg.extraSideberySettings;

      userJsContent = render.renderUserJs allSettings;

      # Build the custom new tab extension. The page itself is shared with
      # Helium, which serves the same files as a plain file:// page.
      customNewTabXpi = pkgs.runCommand "custom-newtab.xpi" { buildInputs = [ pkgs.zip ]; } ''
                mkdir -p tmp_ext
                cp -r ${../startpage}/* tmp_ext/
                cd tmp_ext
                chmod -R +w .
                cat << 'EOF' > manifest.json
        {
          "manifest_version": 2,
          "name": "Custom New Tab",
          "version": "1.0.1",
          "description": "Minimal custom new tab page with Instrument Serif typography and palette theming",
          "browser_specific_settings": {
            "gecko": {
              "id": "custom-newtab@nixconfig.local"
            }
          },
          "chrome_url_overrides": {
            "newtab": "index.html"
          },
          "permissions": []
        }
        EOF
                cat << 'EOF' > colours.css
        ${coloursCss}EOF
                zip -r $out ./*
      '';

      # Discard pinned tabs on startup. Firefox bug 1853047 keeps their content
      # processes alive even when the tabs are restored lazily.
      pinnedUnloadXpi = pkgs.runCommand "pinned-unload.xpi" { buildInputs = [ pkgs.zip ]; } ''
        mkdir -p tmp_ext
        cp -r ${./pinnedunload}/* tmp_ext/
        cd tmp_ext
        chmod -R +w .
        zip -r $out ./*
      '';

      # Extension policy settings.
      autoExtensionSettings = render.extensionSettings {
        inherit (cfg.extensions) enabled packages;
        extraSettings = cfg.extensions.extraExtensionSettings;
        inherit customNewTabXpi pinnedUnloadXpi;
      };
    in
    {
      options.features.firefox = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Whether to enable the custom Firefox module.";
        };

        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.firefox-devedition;
          description = "Firefox package to install.";
        };

        profileName = lib.mkOption {
          type = lib.types.str;
          default = "default";
          description = "Name of the Firefox profile to configure.";
        };

        enableCustomCss = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enables custom CSS stylesheets (toolkit.legacyUserProfileCustomizations.stylesheets = true).";
        };

        userChromeFile = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = ./userChrome.css;
          description = "Path to the userChrome.css file to symlink into the Firefox profile.";
        };

        userContentFile = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = ./userContent.css;
          description = "Path to the userContent.css file to symlink into the Firefox profile.";
        };

        extensions = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Whether to automatically install configured Firefox extensions.";
          };

          packages = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [
              "ublock-origin"
              "sidebery"
              "tridactyl"
            ];
            description = "List of Firefox extension slugs or IDs to auto-install (e.g. ublock-origin, sidebery, bitwarden).";
          };

          extraExtensionSettings = lib.mkOption {
            type = lib.types.attrs;
            default = { };
            description = "Additional raw ExtensionSettings for Firefox enterprise policies.";
          };
        };

        sideberySettings = lib.mkOption {
          type = lib.types.attrs;
          default = defaults.sideberySettings;
          description = "Declarative base settings for Sidebery extension managed via Enterprise Policy (managed storage).";
        };

        extraSideberySettings = lib.mkOption {
          type = lib.types.attrs;
          default = { };
          description = "Additional user preferences to merge into Sidebery managed settings.";
        };

        settings = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.either lib.types.bool (lib.types.either lib.types.int lib.types.str)
          );
          default = defaults.settings;
          description = "Base preferences automatically written to about:config / user.js.";
        };

        extraSettings = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.either lib.types.bool (lib.types.either lib.types.int lib.types.str)
          );
          default = { };
          description = "Additional user preferences to merge into about:config / user.js.";
        };

        policies = lib.mkOption {
          type = lib.types.attrs;
          default = {
            DisableTelemetry = true;
            DisableFirefoxStudies = true;
            DisablePocket = true;
            Homepage = {
              URL = "file://${
                config.users.users.${config.username}.home
              }/.mozilla/firefox/${cfg.profileName}/startpage/index.html";
              Locked = true;
              StartPage = "previous-session";
            };
            SearchEngines = {
              Default = "DuckDuckGo";
              PreventInstalls = true;
            };
          };
          description = "Firefox enterprise policies.";
        };

        defaultBrowser = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Set Firefox as the default web browser for XDG MIME applications.";
        };
      };

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [
          (pkgs.writeShellScriptBin "firefox" ''
            exec ${lib.getExe cfg.package} "$@"
          '')
          pkgs.tridactyl-native
        ];

        # Sidebery settings through managed storage. Sidebery merges this over
        # its local storage, so no storage.js seeding is needed.
        environment.etc."firefox/policies/managed/{3c078156-979c-498b-8990-85f7987dd929}.json".text =
          builtins.toJSON
            {
              name = "{3c078156-979c-498b-8990-85f7987dd929}";
              description = "Managed Storage policy for Sidebery extension";
              type = "storage";
              data = {
                settings = allSideberySettings;
              };
            };

        programs.firefox = {
          enable = true;
          package = lib.mkDefault cfg.package;
          # Preferences go to user.js below. Do not also set
          # programs.firefox.preferences: nixpkgs 26.05 turns that into a locked
          # policy, which makes every preference read only in about:config.
          autoConfig = "";
          policies = lib.mkMerge [
            cfg.policies
            {
              ExtensionSettings = autoExtensionSettings;
            }
          ];
        };

        hjem.users."${config.username}" = {
          files = {
            # Hide the normal Firefox entry so only Developer Edition appears.
            ".local/share/applications/firefox.desktop".text = ''
              [Desktop Entry]
              Type=Application
              Name=Firefox
              NoDisplay=true
            '';

            # Profile setup.
            ".mozilla/firefox/profiles.ini".text = ''
              [Profile0]
              Name=default
              IsRelative=1
              Path=${cfg.profileName}
              Default=1

              [Profile1]
              Name=dev-edition-default
              IsRelative=1
              Path=${cfg.profileName}
              Default=1

              [General]
              StartWithLastProfile=1
              Version=2
            '';

            ".mozilla/firefox/installs.ini".text = ''
              [Default]
              Default=${cfg.profileName}
              Locked=0
            '';

            # Write the preferences to user.js.
            ".mozilla/firefox/${cfg.profileName}/user.js".text = userJsContent;

            # Theme colours and native messaging.
            ".mozilla/firefox/${cfg.profileName}/chrome/colours.css".text = coloursCss;
            ".mozilla/firefox/${cfg.profileName}/startpage/colours.css".text = coloursCss;
            ".mozilla/native-messaging-hosts/tridactyl.json".source =
              "${pkgs.tridactyl-native}/lib/mozilla/native-messaging-hosts/tridactyl.json";
          };

          environment.sessionVariables = {
            MOZ_ALLOW_DOWNGRADE = "1";
          };
        };

        # Live links for the interface files and startpage, so edits apply on
        # refresh or restart without a rebuild.
        nixos.liveLinks = lib.mkMerge [
          {
            firefoxStartpage = {
              source = "${config.nixos.configRepo}/modules/features/apps/startpage";
              target = ".mozilla/firefox/${cfg.profileName}/startpage";
              contents = true;
            };
            firefoxTridactylrcConfig = {
              source = "${config.nixos.configRepo}/modules/features/apps/firefox/tridactylrc";
              target = ".config/tridactyl/tridactylrc";
            };
            firefoxTridactylrcHome = {
              source = "${config.nixos.configRepo}/modules/features/apps/firefox/tridactylrc";
              target = ".tridactylrc";
            };
          }
          (lib.mkIf (cfg.enableCustomCss && cfg.userChromeFile != null) {
            firefoxUserchrome = {
              source =
                if cfg.userChromeFile == ./userChrome.css then
                  "${config.nixos.configRepo}/modules/features/apps/firefox/userChrome.css"
                else
                  cfg.userChromeFile;
              target = ".mozilla/firefox/${cfg.profileName}/chrome/userChrome.css";
            };
          })
          (lib.mkIf (cfg.enableCustomCss && cfg.userContentFile != null) {
            firefoxUsercontent = {
              source =
                if cfg.userContentFile == ./userContent.css then
                  "${config.nixos.configRepo}/modules/features/apps/firefox/userContent.css"
                else
                  cfg.userContentFile;
              target = ".mozilla/firefox/${cfg.profileName}/chrome/userContent.css";
            };
          })
        ];
      };
    };
}
