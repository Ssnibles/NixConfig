# Boot journal error notification.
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
      cfg = config.features.journalErrorNotify;
      noiseEre = lib.escapeShellArg (lib.concatStringsSep "|" config.nixos.journalNoisePatterns);

      checkBootJournalErrors = pkgs.writeShellScriptBin "check-boot-journal-errors" ''
                state_dir="$HOME/.local/state"
                state_file="$state_dir/check-boot-journal-errors.boot-id"
                boot_id=$(${pkgs.coreutils}/bin/cat /proc/sys/kernel/random/boot_id)
                ${pkgs.coreutils}/bin/mkdir -p "$state_dir"

                # A switch can restart the unit because its PATH changes. Only
                # run the boot check once per boot.
                if [ -r "$state_file" ] && [ "$(${pkgs.coreutils}/bin/cat "$state_file")" = "$boot_id" ]; then
                  exit 0
                fi

                # Give the notification service time to start.
                sleep 3

                # Ignore known harmless messages.
                RAW_ERRORS=$(${pkgs.systemd}/bin/journalctl -b -p 0..3 --no-pager -q | ${pkgs.gnugrep}/bin/grep -v -E ${noiseEre} || true)
                ERROR_COUNT=$(echo "$RAW_ERRORS" | ${pkgs.gnugrep}/bin/grep -v '^$' | ${pkgs.coreutils}/bin/wc -l)

                if [ "$ERROR_COUNT" -gt 0 ]; then
                  ERRORS=$(echo "$RAW_ERRORS" | ${pkgs.coreutils}/bin/head -n 5)
                  ${pkgs.libnotify}/bin/notify-send \
                    -u critical \
                    -i dialog-error \
                    -a "Boot Error Checker" \
                    "Boot Errors Detected ($ERROR_COUNT)" \
                    "Found $ERROR_COUNT error(s) in journalctl during boot. Check 'journalctl -b -p err' for details.

        Sample errors:
        $ERRORS" || true
                fi

                printf '%s\n' "$boot_id" > "$state_file"
      '';
    in
    {
      options.features.journalErrorNotify.enable = lib.mkEnableOption "the boot journal error notification service";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [
          checkBootJournalErrors
        ];

        systemd.user.services.check-boot-journal-errors = mkWaylandService {
          description = "Check journalctl for boot errors and trigger desktop notification";
          execStart = "${checkBootJournalErrors}/bin/check-boot-journal-errors";
          type = "oneshot";
          restart = "no";
          # Stay active so a later nixos-rebuild switch does not run the check
          # again and report errors collected since login as boot errors.
          serviceConfig.RemainAfterExit = true;
        };
      };
    };
}
