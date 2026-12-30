# Theme options.
{ lib, ... }:
{
  flake.nixosModules.shared =
    { config, ... }:
    let
      c = config.theme.colours;
      deriveRoles = import ./_roles.nix { inherit lib; };
      derivedRoles = deriveRoles {
        colours = c;
        variant = config.theme.variant;
      };

      # Convert camelCase token names to the kebab-case used by CSS variables.
      cssVarName =
        name:
        lib.strings.stringAsChars (
          ch: if builtins.match "[A-Z]" ch != null then "-${lib.strings.toLower ch}" else ch
        ) name;

      cssColourLines = lib.concatStringsSep "\n" (
        lib.mapAttrsToList (name: value: "    --fx-${cssVarName name}: #${value};") c
      );

      mdColourLines = lib.concatStringsSep "\n" (
        lib.mapAttrsToList (
          name: value: "    --md-sys-color-${cssVarName name}: #${value};"
        ) config.theme.roles
      );
    in
    {
      options.theme = {
        isDark = lib.mkOption {
          type = lib.types.bool;
          default = config.theme.variant == "dark";
          description = "Whether the active palette is dark, derived from theme.variant.";
        };

        # Modules that render config files from @name@ templates share this map,
        # so a placeholder means the same colour everywhere. It holds colours
        # only so consumers can convert every entry consistently.
        templateValues = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = lib.mapAttrs' (name: value: lib.nameValuePair "@${name}@" value) c;
          description = "`@name@` colour placeholders for the active palette.";
        };

        roles = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = derivedRoles;
          description = "Material 3-style colour roles derived from the active palette.";
        };

        cssVariables = lib.mkOption {
          type = lib.types.str;
          default = ''
            :root {
            ${cssColourLines}

                /* Material 3 colour roles. */
            ${mdColourLines}

                color-scheme: ${config.theme.variant};

                /* Shared geometry and motion. */
                --fx-space-xs: 2px;
                --fx-space-sm: 4px;
                --fx-space-md: 8px;
                --fx-space-lg: 12px;
                --fx-radius-sm: 8px;
                --fx-radius: 12px;
                --fx-radius-lg: 28px;
                --fx-highlight-border-width: 2px;
                --fx-ease: cubic-bezier(0.4, 0, 0.2, 1);
                --fx-transition-fast: 0.12s var(--fx-ease);
                --fx-transition: 0.2s var(--fx-ease);
              }
          '';
          description = ''
            The palette and the shared geometry and motion tokens as a CSS
            `:root` block. Every CSS surface reads the same values, so the
            browser chrome and the startpages cannot drift apart.
          '';
        };

        fonts = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = {
            sans = "SF Pro Text";
            monospace = "Maple Mono NR NF";
            serif = "Instrument Serif";
          };
          description = "System typography font family names.";
        };
      };

      config = {
        assertions = [
          {
            assertion = builtins.hasAttr config.theme.active config.theme.schemes;
            message = "theme.active \"${config.theme.active}\" is not defined in theme.schemes.";
          }
        ];

        # System appearance for GTK, libadwaita, portals and Flatpak apps.
        # Lock the key so user-side appearance toggles cannot drift from Nix.
        programs.dconf.profiles.user.databases = [
          {
            settings."org/gnome/desktop/interface" = {
              color-scheme = if config.theme.variant == "dark" then "prefer-dark" else "prefer-light";
            };
            lockAll = true;
          }
        ];
      };
    };
}
