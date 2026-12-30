# Wallpaper deployment and rendering.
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
      wallpaperSource = "${../../../assets/wallpapers}/${config.wallpaper}";
      home = config.users.users.${config.username}.home;
      wallpaperLink = "${home}/Pictures/wallpaper";
      stateDir = "${home}/.cache";
      stateFile = "${stateDir}/wallpaper-source";

      # switch-to-configuration restarts user units before Hjem updates the
      # wallpaper symlink. Point swaybg at the store path directly, and run the
      # reload actions only after the switch and Hjem have finished so the new
      # wallpaper link and generated files are all in place.
      wallpaperReload = pkgs.writeShellScript "wallpaper-reload" ''
        state=${lib.escapeShellArg stateFile}
        current=${lib.escapeShellArg wallpaperSource}
        previous=$(${pkgs.coreutils}/bin/cat "$state" 2>/dev/null || true)
        ${pkgs.coreutils}/bin/mkdir -p ${lib.escapeShellArg stateDir}

        if [ "$previous" = "$current" ]; then
          exit 0
        fi

        has_switch=false
        if ${pkgs.procps}/bin/pgrep -f switch-to-configuration >/dev/null 2>&1; then
          has_switch=true
        fi
        if [ -z "$previous" ] && [ "$has_switch" = false ]; then
          printf '%s\n' "$current" > "$state"
          exit 0
        fi

        has_mango=false
        if command -v mmsg >/dev/null 2>&1 && [ -n "''${MANGO_INSTANCE_SIGNATURE:-}" ]; then
          has_mango=true
        fi
        has_shell=false
        if command -v qs-restart >/dev/null 2>&1 &&
          { ${pkgs.procps}/bin/pgrep -f quickshell >/dev/null 2>&1 || [ "$has_switch" = true ]; }; then
          has_shell=true
        fi

        printf '%s\n' "$current" > "$state"
        if [ "$has_mango" = false ] && [ "$has_shell" = false ]; then
          exit 0
        fi

        (
          tries=0
          while [ "$tries" -lt 100 ]; do
            target=$(${pkgs.coreutils}/bin/readlink -f ${lib.escapeShellArg wallpaperLink} 2>/dev/null || true)
            if [ "$target" = "$current" ] &&
              ! ${pkgs.procps}/bin/pgrep -f switch-to-configuration >/dev/null 2>&1; then
              break
            fi
            ${pkgs.coreutils}/bin/sleep 0.1
            tries=$((tries + 1))
          done
          if [ "$has_mango" = true ]; then
            mmsg dispatch reload_config >/dev/null 2>&1 || true
          fi
          if [ "$has_shell" = true ]; then
            qs-restart
          fi
        ) >/dev/null 2>&1 &
      '';

      swaybgService = mkWaylandService {
        description = "Wayland wallpaper renderer";
        execStart = "${pkgs.swaybg}/bin/swaybg -i ${lib.escapeShellArg wallpaperSource} -m fill";
        path = [
          pkgs.procps
          pkgs.coreutils
        ];
        restart = "always";
        serviceConfig = {
          ExecStartPre = [ "-${pkgs.procps}/bin/pkill -x swaybg" ];
          ExecStartPost = [ wallpaperReload ];
        };
      };
    in
    {
      config = {
        hjem.users.${config.username} = {
          files = lib.genAttrs config.wallpaperDestinations (_: {
            source = wallpaperSource;
          });
        };

        systemd.user.services.swaybg = lib.mkIf (config.wallpaperDestinations != [ ]) (
          swaybgService
          // {
            # switch-to-configuration restarts the active unit when this changes.
            restartTriggers = [ wallpaperSource ];
          }
        );
      };
    };
}
