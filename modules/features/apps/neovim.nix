# Neovim from the nightly overlay. Nix owns the package, plugins and toolchain;
# the Lua tree in modules/features/nvim-src owns configuration and is symlinked
# into the home directory, so Lua edits need no rebuild.
{ inputs, ... }:
{
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.neovim;
      home = config.users.users.${config.username}.home;
      renderPalette = import ./neovim/_palette.nix;
      paletteLua = renderPalette {
        colours = config.theme.colours;
        isDark = config.theme.isDark;
      };
      packages = import ./neovim/_packages.nix {
        inherit
          pkgs
          lib
          inputs
          home
          ;
      };
      inherit (packages) neovim junitJar;
    in
    {
      options.features.neovim.enable = lib.mkEnableOption "the Neovim configuration and toolchain";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [
          neovim
          pkgs.neovim-remote
        ];

        # Link the Lua tree into ~/.config/nvim. Root gets the same link so
        # `sudo nvim` runs the same configuration.
        nixos.liveLinks = {
          nvimConfig = {
            source = "${config.nixos.configRepo}/modules/features/nvim-src";
            target = ".config/nvim";
          };
          nvimConfigRoot = {
            source = "${config.nixos.configRepo}/modules/features/nvim-src";
            target = ".config/nvim";
            user = "root";
          };
        };

        hjem.users."${config.username}".files = {
          ".local/share/nvim/nvim-palette.lua".text = paletteLua;
          ".local/share/nvim/neotest-java/${junitJar.name}".source = junitJar;
        };
      };
    };
}
