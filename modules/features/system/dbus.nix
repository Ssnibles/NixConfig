# D-Bus service directory cleanup and service tuning.
# NixOS lists the same service files in session.conf and the system profile, and
# some packages are added twice. dbus-broker scans every listed directory, so
# the repeats produce duplicate name warnings.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.services.dbus;

      dbusConf = pkgs.makeDBusConf.override {
        inherit (cfg) apparmor;
        dbus = cfg.dbusPackage;
        suidHelper = "${config.security.wrapperDir}/dbus-daemon-launch-helper";
        serviceDirectories = cfg.packages;
      };
    in
    {
      environment.etc."dbus-1".source = lib.mkForce (
        pkgs.runCommand "dbus-1" { preferLocalBuild = true; } ''
          export PATH=${
            lib.makeBinPath [
              pkgs.coreutils
              pkgs.gnused
              pkgs.gawk
            ]
          }

          cp -r ${dbusConf} $out
          chmod -R u+w $out

          session=$out/session.conf
          services=${config.system.path}/share/dbus-1/services

          # Put every directive on its own line so they can be filtered.
          sed -e 's#</servicedir>#</servicedir>\n#g' \
              -e 's#</includedir>#</includedir>\n#g' \
              "$session" > "$session.split"

          # Keep only the first copy of each directive.
          awk '!seen[$0]++' "$session.split" > "$session.unique"

          : > "$session.filtered"
          while IFS= read -r line; do
            case "$line" in
              *'<servicedir>'*)
                dir=$(printf '%s\n' "$line" | sed -n 's#.*<servicedir>\([^<]*\)</servicedir>.*#\1#p')
                keep=0
                for file in "$dir"/*.service; do
                  [ -e "$file" ] || continue
                  [ -e "$services/$(basename "$file")" ] || {
                    keep=1
                    break
                  }
                done
                if [ "$keep" -eq 1 ]; then
                  printf '%s\n' "$line" >> "$session.filtered"
                fi
                ;;
              *)
                printf '%s\n' "$line" >> "$session.filtered"
                ;;
            esac
          done < "$session.unique"

          mv "$session.filtered" "$session"
          rm -f "$session.split" "$session.unique"
        ''
      );

      # Keep GUI applications alive across nixos-rebuild.
      systemd.services = {
        dbus-broker = {
          restartIfChanged = false;
          restartTriggers = lib.mkForce [ ];
          serviceConfig.LogFilterPatterns = map (p: "~${p}") config.nixos.journalNoisePatterns;
        };
        dbus = {
          restartIfChanged = false;
          restartTriggers = lib.mkForce [ ];
          serviceConfig.LogFilterPatterns = map (p: "~${p}") config.nixos.journalNoisePatterns;
        };
      };

      systemd.user.services = {
        dbus-broker = {
          restartIfChanged = false;
          restartTriggers = lib.mkForce [ ];
        };
        dbus = {
          restartIfChanged = false;
          restartTriggers = lib.mkForce [ ];
        };
      };
    };
}
