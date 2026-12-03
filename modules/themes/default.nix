# Theme options.
{ lib, ... }:
{
  flake.nixosModules.shared =
    { config, ... }:
    let
      colourNames = [
        "bg"
        "bgRaised"
        "bgSubtle"
        "border"
        "fg"
        "fgMid"
        "fgDim"
        "accent"
        "teal"
        "purple"
        "green"
        "yellow"
        "red"
        "orange"
      ];
    in
    {
      options.theme = {
        active = lib.mkOption {
          type = lib.types.enum (builtins.attrNames config.theme.schemes);
          default = "vague";
          description = "Active colour palette scheme name defined in themes/palette.nix.";
        };

        colours = lib.mkOption {
          type = lib.types.submodule {
            options = lib.genAttrs colourNames (_: lib.mkOption { type = lib.types.str; });
          };
          description = "HEX colour attributes injected globally for UI styling.";
        };

        cssVariables = lib.mkOption {
          type = lib.types.str;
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

      config.theme.cssVariables =
        let
          c = config.theme.colours;
        in
        ''
          :root {
            --fx-bg: #${c.bg};
            --fx-bg-raised: #${c.bgRaised};
            --fx-bg-subtle: #${c.bgSubtle};
            --fx-border: #${c.border};
            --fx-fg: #${c.fg};
            --fx-fg-mid: #${c.fgMid};
            --fx-fg-dim: #${c.fgDim};
            --fx-accent: #${c.accent};
            --fx-teal: #${c.teal};
            --fx-purple: #${c.purple};
            --fx-red: #${c.red};
            --fx-orange: #${c.orange};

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
    };
}
