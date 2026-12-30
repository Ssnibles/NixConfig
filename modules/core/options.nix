# Global options and shared defaults.
# Feature defaults live in the modules that own them, or in hosts/baseline.nix.
# Only put a value here when it is genuinely global.
#
# The short top-level names (`username`, `wallpaper`, `theme`, `features`) are
# the config's public option namespace. Host metadata lives under `nixos.*`.
_: {
  flake.nixosModules.shared =
    { config, lib, ... }:
    {
      options = {
        username = lib.mkOption {
          type = lib.types.str;
          default = "josh";
          description = "Primary user account name used across system evaluation.";
        };

        wallpaper = lib.mkOption {
          type = lib.types.enum (
            builtins.attrNames (
              lib.filterAttrs (_: type: type == "regular") (builtins.readDir ../../assets/wallpapers)
            )
          );
          default = config.theme.wallpaper;
          defaultText = lib.literalExpression "config.theme.wallpaper";
          description = ''
            Active wallpaper filename located in assets/wallpapers/. Defaults to
            the active theme's wallpaper; set it explicitly to override that.
          '';
        };

        wallpaperDestinations = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          apply = lib.unique;
          description = "Target user relative paths where active wallpaper should be deployed.";
        };
      };

      # Hosts set this themselves. The neutral default means a host that has
      # not been classified yet gets no role-specific behaviour.
      options.nixos.hostRole = lib.mkOption {
        type = lib.types.str;
        default = "generic";
        description = "Host role, used by shared modules that need host-specific behaviour.";
      };

      options.nixos.journalNoisePatterns = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [
          "Ignoring duplicate name"
          "gkr-pam: unable to locate daemon control file"
          "bluetoothd.*Failed to set"
          "i2c_hid_acpi.*incomplete report"
          # The CS35L41 amps report a power-up timeout when they are already up.
          "cs35l41.*Failed waiting for CS35L41_PUP_DONE_MASK"
          "graphical-session.target"
          "wayland-session.target"
          "systemd-coredump.*vicinae"
        ];
        description = ''
          Regexes for known harmless journal messages. Used for systemd
          LogFilterPatterns and the boot error notification.
        '';
      };

      # systemd wants the noise patterns as extended regexes prefixed with `~`.
      # Derive it once so every unit filters the same set.
      options.nixos.journalLogFilterPatterns = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = map (pattern: "~${pattern}") config.nixos.journalNoisePatterns;
        defaultText = lib.literalExpression ''map (pattern: "~''${pattern}") config.nixos.journalNoisePatterns'';
        description = "systemd LogFilterPatterns built from nixos.journalNoisePatterns.";
      };
    };
}
