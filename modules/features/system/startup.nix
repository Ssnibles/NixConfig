# Wayland session and clipboard services.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      mkWaylandService,
      ...
    }:
    {
      environment.systemPackages = with pkgs; [
        wl-clip-persist
      ];

      systemd.user = {
        targets.wayland-session = {
          description = "Wayland session target";
          bindsTo = [ "graphical-session.target" ];
          wants = [ "graphical-session-pre.target" ];
          after = [ "graphical-session-pre.target" ];
        };

        sockets.speech-dispatcher.enable = false;

        services = {
          # Keep the clipboard alive after the source application exits.
          clipboard-persist = mkWaylandService {
            description = "Persist Wayland clipboard (regular and primary) after source application exits";
            execStart = "${pkgs.wl-clip-persist}/bin/wl-clip-persist --clipboard both";
          };
        };
      };
    };
}
