# FL Studio under Wine. Hosts that want it enable features.flstudio.
# Image-Line only ships a Windows build and the licence lives in an account,
# so the prefix is built on first run instead of by Nix.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.flstudio;

      wine = pkgs.wineWow64Packages.staging;

      # Wine strips the 64 from a system32 dll name when it resolves the unix
      # half, so wineasio64.dll is looked up as wineasio.dll. The nixpkgs
      # package cannot rename its own output, so point WINEDLLPATH at a tree
      # that carries both names.
      wineasio-dlls = pkgs.runCommandLocal "wineasio-dlls" { } ''
        mkdir -p $out/x86_64-windows $out/x86_64-unix
        ln -s ${pkgs.wineasio}/lib/wine/x86_64-windows/wineasio64.dll $out/x86_64-windows/wineasio.dll
        ln -s ${pkgs.wineasio}/lib/wine/x86_64-unix/wineasio64.dll.so $out/x86_64-unix/wineasio.dll.so
      '';

      # WineASIO defaults to a 1024 sample buffer, about 21 ms per block. Seed
      # 256 once; after that the ASIO panel owns these keys and the import is
      # skipped.
      wineasio-defaults = pkgs.writeText "wineasio-defaults.reg" ''
        REGEDIT4

        [HKEY_CURRENT_USER\Software\Wine\WineASIO]
        "Autostart server"=dword:00000000
        "Connect to hardware"=dword:00000001
        "Fixed buffersize"=dword:00000001
        "Number of inputs"=dword:00000010
        "Number of outputs"=dword:00000010
        "Preferred buffersize"=dword:00000100
      '';

      flstudio = pkgs.writeShellApplication {
        name = "flstudio";
        runtimeInputs = [
          wine
          pkgs.winetricks
          pkgs.wineasio
          pkgs.coreutils
        ];
        text = ''
          prefix="''${XDG_DATA_HOME:-$HOME/.local/share}/flstudio"

          export WINEPREFIX="$prefix/prefix"
          export WINEARCH=win64
          export WINEDEBUG="''${WINEDEBUG:--all}"
          export WINEDLLPATH="${wineasio-dlls}"

          # WineASIO links libjack.so.0 and the store copy is the one that
          # talks to PipeWire's JACK server.
          export LD_LIBRARY_PATH="${pkgs.pipewire.jack}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

          setup() {
            if [ ! -d "$WINEPREFIX/drive_c" ]; then
              # wineboot creates the prefix but not the directories above it.
              mkdir -p "$WINEPREFIX"
              wineboot --init
              winetricks -q corefonts gdiplus vcrun2019
            fi

            install -Dm644 \
              "${pkgs.wineasio}/lib/wine/x86_64-windows/wineasio64.dll" \
              "$WINEPREFIX/drive_c/windows/system32/wineasio64.dll"

            if ! wine reg query 'HKLM\Software\ASIO\WineASIO' >/dev/null 2>&1; then
              wine regsvr32 /s 'C:\windows\system32\wineasio64.dll'
              wine reg import "$(winepath -w ${wineasio-defaults})"
            fi
          }

          find_fl() {
            local exe
            for exe in "$WINEPREFIX"/drive_c/Program\ Files/Image-Line/*/FL64.exe; do
              if [ -f "$exe" ]; then
                printf '%s\n' "$exe"
                return 0
              fi
            done
            return 1
          }

          usage() {
            cat <<'EOF'
          usage: flstudio [command]

            run                      launch FL Studio (default)
            setup                    create the prefix and register WineASIO
            install <installer.exe>  run the downloaded FL Studio installer
            settings                 open the WineASIO buffer size panel
            winetricks <args...>     winetricks against the FL Studio prefix
            winecfg                  open the prefix's winecfg
          EOF
          }

          command="''${1:-run}"
          if [ "$#" -gt 0 ]; then
            shift
          fi

          case "$command" in
            run)
              setup
              exe=$(find_fl) || {
                echo "flstudio: no FL Studio install found." >&2
                echo "flstudio: download the installer from Image-Line, then run 'flstudio install <file.exe>'." >&2
                exit 1
              }
              wine "$exe" "$@"
              ;;
            setup)
              setup
              ;;
            install)
              if [ "$#" -ne 1 ]; then
                usage >&2
                exit 1
              fi
              setup
              wine "$(winepath -w "$1")"
              ;;
            settings)
              setup
              exec wineasio-settings
              ;;
            winetricks)
              winetricks "$@"
              ;;
            winecfg)
              winecfg
              ;;
            *)
              usage >&2
              exit 1
              ;;
          esac
        '';
      };
    in
    {
      options.features.flstudio.enable = lib.mkEnableOption "FL Studio under Wine with WineASIO";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [ flstudio ];

        # PipeWire's default 1024 sample quantum is 21 ms per block, which is
        # far too coarse to play into. Lower it for every client rather than
        # only FL: a graph period is a global property.
        services.pipewire.extraConfig.pipewire."99-flstudio" = {
          "context.properties" = {
            default.clock.quantum = 256;
          };
        };
      };
    };
}
