# Syncthing file synchronisation.
_: {
  flake.nixosModules.shared =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.features.syncthing;
      home = config.users.users.${config.username}.home;
    in
    {
      options.features.syncthing.enable = lib.mkEnableOption "Syncthing peer-to-peer folder synchronisation with the homeserver";

      config = lib.mkIf cfg.enable {
        services.syncthing = {
          enable = true;
          user = config.username;
          group = "users";
          # Base path for synchronised folders. The database lives in
          # configDir, which is set below.
          dataDir = home;
          configDir = "${home}/.config/syncthing";
          guiAddress = "127.0.0.1:8384";
          openDefaultPorts = true;

          # Keep devices and folders that were added or accepted at runtime.
          overrideDevices = false;
          overrideFolders = false;

          settings = {
            devices = {
              "homeserver" = {
                id = "4V7XZFM-QEHVMHV-OYQXCV2-WBDIHJI-WYOPD46-KHIOD22-352EP6X-FY3DEAB";
                addresses = [
                  "tcp://homeserver:22000"
                  "dynamic"
                ];
                # Off, so a folder shared by the homeserver does not land here
                # at ~/<label> with no directory and fail every scan. Shares
                # are accepted in the GUI or added below.
                autoAcceptFolders = false;
              };
            };

            folders = {
              "Documents" = {
                id = "pfqwn-dke5x";
                path = "${home}/Documents";
                devices = [ "homeserver" ];
              };
              "Calibre Library" = {
                id = "calibre-6t9xk";
                path = "${home}/data/Media/Calibre Library";
                type = "sendonly";
                devices = [ "homeserver" ];
              };
            };

            options = {
              # Battery saving: no internet relaying or global discovery.
              globalAnnounceEnabled = false;
              relaysEnabled = false;
              natEnabled = false;
              localAnnounceEnabled = true; # Discovery on the local network.
              urAccepted = -1; # No usage reporting.
              defaultFolderPath = "~";
            };
            gui = {
              theme = "dark";
            };
          };
        };

        systemd.services = {
          syncthing = {
            serviceConfig.WorkingDirectory = home;
            # Start at graphical.target so early boot is not delayed.
            wantedBy = lib.mkForce [ "graphical.target" ];
          };
          syncthing-init.wantedBy = lib.mkForce [ "graphical.target" ];
        };
      };
    };
}
