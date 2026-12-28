# 3D printing tools. Hosts that need them enable features.threeDPrinting.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.threeDPrinting;
    in
    {
      options.features.threeDPrinting.enable = lib.mkEnableOption "LycheeSlicer and UVtools for 3D printing";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [
          pkgs.lycheeslicer
          pkgs.uvtools
        ];

        # Browser sign-in redirects to lycheeslicer://; without a handler
        # xdg-open falls back to the browser and opens another window.
        features.defaultApps.extraAssociations."x-scheme-handler/lycheeslicer" = [
          "Lychee Slicer.desktop"
        ];
      };
    };
}
