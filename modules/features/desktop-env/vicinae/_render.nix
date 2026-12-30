# Pure Vicinae theme and settings rendering.
{ colours, isDark }:
let
  inherit (colours)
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
  theme = if isDark then "dark" else "light";
in
{
  themeToml = ''
    [meta]
    version = 1
    name = "nixconfig"
    description = "Generated from theme colours"
    variant = "${theme}"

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

  settingsJson = ''
    {
      "theme": {
        "dark": {
          "name": "nixconfig"
        },
        "light": {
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
}
