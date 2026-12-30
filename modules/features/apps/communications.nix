# Chat clients.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.communications;
    in
    {
      options.features.communications.enable = lib.mkEnableOption "chat clients";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = with pkgs; [
          vesktop
          concord-tui
        ];
      };
    };
}
