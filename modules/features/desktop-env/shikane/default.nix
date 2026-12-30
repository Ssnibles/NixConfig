# Shikane display profiles.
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
      cfg = config.features.shikane;
    in
    {
      options.features.shikane.enable = lib.mkEnableOption "the Shikane dynamic display profile daemon";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = with pkgs; [
          shikane
        ];

        systemd.user.services.shikane = mkWaylandService {
          description = "Shikane dynamic display configuration daemon";
          execStart = "${pkgs.shikane}/bin/shikane --timeout 1000";
          path = [ pkgs.libnotify ];
          restart = "always";
        };

        hjem.users."${config.username}" = {
          files = {
            ".config/shikane/config.toml" = {
              text = import ./_config.nix { inherit pkgs; };
            };
          };
        };
      };
    };
}
