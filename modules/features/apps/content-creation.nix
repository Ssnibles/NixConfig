# Audio and video tools.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.contentCreation;
    in
    {
      options.features.contentCreation.enable = lib.mkEnableOption "audio and video tools";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = with pkgs; [
          ffmpeg
          flac
        ];
      };
    };
}
