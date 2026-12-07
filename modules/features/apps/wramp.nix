# WRAMP toolchain in Distrobox.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      mkDistroboxTool,
      ...
    }:
    let
      cfg = config.features.wramp;

      container = "wramp";
      setupScript = "${config.nixos.configRepo}/assets/setup_wramp.sh";

      # Run each WRAMP tool inside the container. wsim launches the simulator.
      wrampTools = [
        "wasm"
        "wlink"
        "wobj"
        "wcc"
        "remote"
        "trim"
        "wsim"
      ];

      wsimDesktop = pkgs.makeDesktopItem {
        name = "wsim";
        desktopName = "WRAMP Simulator";
        comment = "Simulator for the WRAMP CPU";
        exec = "wsim";
        icon = "utilities-terminal";
        categories = [ "Development" ];
        terminal = false;
      };
    in
    {
      options.features.wramp.enable = lib.mkEnableOption "the WRAMP toolchain and wsim simulator Distrobox launchers";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [
          wsimDesktop
        ]
        ++ map (name: mkDistroboxTool { inherit container setupScript name; }) wrampTools;
      };
    };
}
