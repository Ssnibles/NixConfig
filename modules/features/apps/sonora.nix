# Sonora music client.
# The upstream module wraps the binary for WebKit, GStreamer and ALSA, and
# sets programs.sonora.package from the flake input. The upstream binary cache
# is added only when the feature is enabled.
{ inputs, ... }:
{
  flake.nixosModules.shared =
    {
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.sonora;
    in
    {
      imports = [ inputs.sonora.nixosModules.default ];

      options.features.sonora.enable = lib.mkEnableOption "the Sonora music client";

      config = lib.mkIf cfg.enable {
        programs.sonora.enable = true;

        nix.settings = {
          substituters = [ "https://sonora.cachix.org" ];
          trusted-public-keys = [
            "sonora.cachix.org-1:qbPeDsvZPbwUWHpQS5Oe0bjz5oHAVscHem+MCzwrc9Q="
          ];
        };
      };
    };
}
