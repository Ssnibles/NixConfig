# Vicinae launcher.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      mkWaylandService,
      ...
    }:
    let
      cfg = config.features.vicinae;

      inherit (config.theme.colours)
        bg
        bgRaised
        border
        fg
        accent
        teal
        purple
        green
        yellow
        red
        orange
        ;
    in
    {
      options.features.vicinae.enable = lib.mkEnableOption "the Vicinae application launcher daemon with themed styling and clipboard history";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = with pkgs; [ vicinae ];

        hjem.users."${config.username}" = {
          files = {
            ".local/share/vicinae/snippets/.keep" = {
              text = "";
            };
            ".local/share/vicinae/themes/nixconfig.toml" = {
              text = ''
                [meta]
                version = 1
                name = "nixconfig"
                description = "Generated from theme colours"
                variant = "dark"

                [colors.core]
                background = "#${bg}"
                foreground = "#${fg}"
                secondary_background = "#${bgRaised}"
                border = "#${border}"
                accent = "#${accent}"

                [colors.accents]
                blue = "#${accent}"
                green = "#${green}"
                magenta = "#${purple}"
                orange = "#${orange}"
                purple = "#${purple}"
                red = "#${red}"
                yellow = "#${yellow}"
                cyan = "#${teal}"
              '';
            };
            ".config/vicinae/settings.json" = {
              text = ''
                {
                  "theme": {
                    "dark": {
                      "name": "nixconfig"
                    }
                  },
                  "keybinds": {
                    "toggle-action-panel": "control+return"
                  },
                  "launcher_window": {
                    "layer_shell": {
                      "enabled": true,
                      "layer": "overlay"
                    }
                  },
                  "snippets": {
                    "enabled": false
                  },
                  "favorites": [
                    "clipboard:history"
                  ],
                  "fallbacks": [],
                  "providers": {
                    "clipboard": {
                      "entrypoints": {
                        "history": {
                          "preferences": {
                            "defaultAction": "paste"
                          }
                        }
                      }
                    },
                    "files": {
                      "preferences": {
                        "autoIndexing": false
                      },
                      "entrypoints": {
                        "search": {
                          "enabled": false
                        }
                      }
                    }
                  }
                }
              '';
            };
          };
        };

        systemd.user.services.vicinae-server = mkWaylandService {
          description = "Vicinae application launcher server";
          execStart = "${pkgs.vicinae}/bin/vicinae server";
          # Vicinae uses pactl for audio, but PipeWire does not put the
          # PulseAudio tools on PATH. Add them so the audio provider works.
          path = [ pkgs.pulseaudio ];
          environment = {
            QT_QPA_PLATFORM = "wayland;xcb";
            ELECTRON_OZONE_PLATFORM_HINT = "auto";
            # The input server injects the paste keypress through /dev/uinput,
            # which is root-only, so it runs behind the capability wrapper.
            VICINAE_INPUT_SERVER_BIN = "/run/wrappers/bin/vicinae-input-server";
          };
          serviceConfig.ExecStartPre = [
            "${pkgs.coreutils}/bin/mkdir -p %h/.local/share/vicinae/snippets"
          ];
        };

        # Without this the input server cannot open /dev/uinput, reports no
        # injection capability, and the clipboard history silently falls back
        # to copy on return. Upstream ships the same wrapper from its NixOS
        # module; nixpkgs has no module, so the package sets neither.
        security.wrappers.vicinae-input-server = {
          source = "${pkgs.vicinae}/libexec/vicinae/vicinae-input-server";
          capabilities = "cap_dac_override+ep";
          owner = "root";
          group = "root";
        };
      };
    };
}
