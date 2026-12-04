# Settings shared by every host.
# Bootloader, graphics, login manager, keyboard remaps, swap, and systemd tuning.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      config,
      ...
    }:
    {
      nixpkgs.hostPlatform = "x86_64-linux";

      boot = {
        loader = {
          limine = {
            enable = true;
            maxGenerations = 10;
          };
          efi.canTouchEfiVariables = true;
          timeout = 5;
        };
        kernelPackages = pkgs.linuxPackages_latest;

        initrd = {
          compressor = "zstd";
          compressorArgs = [ "-1" ];
        };

        consoleLogLevel = 0;
        kernelParams = [
          "8250.nr_uarts=0"
          "quiet"
          "loglevel=3"
          "rd.systemd.show_status=false"
          "rd.udev.log_level=3"
          "udev.log_priority=3"
        ];
        kernel.sysctl = {
          "vm.swappiness" = 10;
          "vm.vfs_cache_pressure" = 50;
          # Games/Proton, some JVM and Android tooling.
          "vm.max_map_count" = 2147483642;
          # File-watcher headroom for LSPs, cargo-watch, vite and syncthing.
          "fs.inotify.max_user_watches" = 524288;
          "fs.inotify.max_user_instances" = 1024;
        };
      };

      hardware = {
        graphics = {
          enable = true;
          enable32Bit = true;
        };

        keyboard.qmk.enable = true;
      };

      environment = {
        sessionVariables = {
          NIXOS_OZONE_WL = "1";
          ELECTRON_OZONE_PLATFORM_HINT = "auto";
        };
      };

      services = {
        journald.settings.Journal = {
          SystemMaxUse = "50M";
          SystemMaxFileSize = "10M";
          RateLimitIntervalSec = "30s";
          RateLimitBurst = 1000;
        };
        upower.enable = true;

        displayManager.ly.enable = true;
        gnome.gnome-keyring.enable = true;
        # Swap Caps Lock and Escape at kernel level.
        udev.extraHwdb = ''
          evdev:atkbd:dmi:bvn*:bvr*:bd*:svn*:pn*:pvr*
           KEYBOARD_KEY_3a=esc
           KEYBOARD_KEY_01=capslock
          evdev:input:b*v*
           KEYBOARD_KEY_70039=esc
           KEYBOARD_KEY_70029=capslock
        '';
      };

      security = {
        pam.services.ly.enableGnomeKeyring = true;
        # Show asterisks while typing a sudo password.
        sudo.extraConfig = "Defaults pwfeedback";
        apparmor.enable = true;
      };

      fileSystems."/" = {
        options = [ "noatime" ];
      };

      # In-memory compressed swap avoids SSD wear and NVMe wakeups.
      zramSwap = {
        enable = true;
        algorithm = "zstd";
        memoryPercent = 50;
        priority = 100;
      };
      systemd = {
        services = {
          NetworkManager-wait-online.enable = false;
          systemd-boot-random-seed.enable = false;

          display-manager.serviceConfig.LogFilterPatterns = map (
            p: "~${p}"
          ) config.nixos.journalNoisePatterns;
        };
      };
    };
}
