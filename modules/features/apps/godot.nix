# Godot 4 game development. Hosts that want it enable features.godot.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.godot;
    in
    {
      options.features.godot.enable = lib.mkEnableOption "Godot 4 with Rust (gdext) and GDScript tooling";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = with pkgs; [
          godot_4
          gdtoolkit_4
          cargo-watch
          pkg-config
          llvmPackages.libclang
        ];

        # gdext's build script uses bindgen, which loads libclang at build time.
        environment.sessionVariables.LIBCLANG_PATH = "${pkgs.llvmPackages.libclang.lib}/lib";
      };
    };
}
