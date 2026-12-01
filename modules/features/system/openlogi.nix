# OpenLogi for Logitech HID++ peripherals.
# Replaces Solaar and the vendor's Options+ app. The module installs the
# package with its udev rules, and the agent runs as a user service so button
# maps and pointer settings survive without the GUI being open.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.openlogi;
    in
    {
      options.features.openlogi.enable = lib.mkEnableOption "OpenLogi for Logitech HID++ peripherals";

      config = lib.mkIf cfg.enable {
        programs.openlogi.enable = true;

        # The kernel matches the Logi Bolt receiver (046d:c548) against
        # hid-multitouch, which stalls the MX Master 4 report stream for up to a
        # second. Unbind the phantom panel interface; the receiver re-reads its
        # descriptor a few seconds after enumeration, so poll on add as well as
        # handling bind directly.
        services.udev.extraRules =
          let
            unbind = pkgs.writeShellApplication {
              name = "unbind-bolt-multitouch";
              runtimeInputs = [ pkgs.coreutils ];
              text = ''
                for _ in $(seq 40); do
                  for device in /sys/bus/hid/devices/*; do
                    [ "$(cat "$device/modalias" 2>/dev/null)" = hid:b0003g0004v0000046Dp0000C548 ] || continue
                    [ "$(basename "$(readlink -f "$device/driver" 2>/dev/null)")" = hid-multitouch ] || continue
                    basename "$device" > /sys/bus/hid/drivers/hid-multitouch/unbind
                    exit 0
                  done
                  sleep 0.1
                done
              '';
            };
          in
          lib.mkAfter ''
            ACTION=="add|bind", SUBSYSTEM=="hid", ENV{MODALIAS}=="hid:b0003g0004v0000046Dp0000C548", RUN+="${lib.getExe unbind}"
          '';

        # Start after the compositor imports WAYLAND_DISPLAY, DISPLAY, and
        # XDG_CURRENT_DESKTOP into systemd --user so openlogi-overlay can open
        # the Actions Ring window on Wayland.
        systemd.user.services.openlogi-agent = {
          description = "OpenLogi background agent";
          wantedBy = [ "wayland-session.target" ];
          partOf = [ "wayland-session.target" ];
          after = [ "wayland-session.target" ];

          # Button scripts run through /bin/sh with this unit's environment.
          # Put the compositor IPC client on PATH so RunShellCommand bindings
          # such as `mmsg dispatch toggle_special_tag` can reach the session.
          path = lib.optionals config.features.mangowc.enable [
            config.programs.mango.package
          ];

          serviceConfig = {
            Type = "simple";
            ExecStart = lib.getExe' pkgs.openlogi "openlogi-agent";
            Restart = "on-failure";
            RestartSec = 5;
          };
        };
      };
    };
}
