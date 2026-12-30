# Foot terminal.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.foot;
      home = config.users.users.${config.username}.home;

      renderConfig = import ./foot/_config.nix;
      footConfig = renderConfig {
        colours = config.theme.colours;
        inherit (config.theme) isDark;
        inherit home;
        monospace = config.theme.fonts.monospace;
      };
    in
    {
      options.features.foot.enable = lib.mkEnableOption "the Foot terminal emulator with the foot-server service";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [ pkgs.foot ];

        systemd.user.services.foot-server = {
          description = "Foot terminal server";
          documentation = [ "man:foot(1)" ];
          wantedBy = [ "graphical-session.target" ];
          partOf = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          aliases = [ "foot.service" ];
          unitConfig = {
            ConditionEnvironment = "WAYLAND_DISPLAY";
          };
          path = [ config.system.path ];
          serviceConfig = {
            Type = "simple";
            ExecStart = "${pkgs.foot}/bin/foot --server";
            Restart = "on-failure";
            RestartSec = 2;
          };
        };

        hjem.users."${config.username}" = {
          files = {
            ".config/foot/foot.ini" = {
              text = footConfig.footIni;
            };
            ".config/foot/colours.ini" = {
              text = footConfig.coloursIni;
            };
          };
        };
      };
    };
}
