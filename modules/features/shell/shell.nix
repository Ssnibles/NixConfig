# Interactive shell setup.
{ self, ... }:
{
  flake.nixosModules.shared =
    {
      pkgs,
      config,
      ...
    }:
    let
      c = config.theme.colours;
      starshipConfig = import ./_starship.nix;
      aliases = import ./_aliases.nix { configRepo = config.nixos.configRepo; };
      fish = import ./_fish.nix {
        colours = c;
        configRepo = config.nixos.configRepo;
        ntfyDoneTopic = config.sops.secrets.ntfy_done_topic.path;
        ntfyDoneToken = config.sops.secrets.ntfy_done_token.path;
        ntfyPiToken = config.sops.secrets.ntfy_pi_token.path;
      };
    in
    {
      users.users."${config.username}".shell = pkgs.fish;

      environment = {
        systemPackages = with pkgs; [
          any-nix-shell
          fishPlugins.fzf-fish
          fishPlugins.autopair
          # Not in nixpkgs; see packages/pokeget.
          self.packages.${pkgs.stdenv.hostPlatform.system}.pokeget
          self.packages.${pkgs.stdenv.hostPlatform.system}.ntfy-done
        ];
        # man and ping are fish functions rather than aliases: both need to fall
        # back to the real utility instead of breaking common invocations.
        inherit (aliases) shellAliases sessionVariables;
      };

      programs = {
        zoxide = {
          enable = true;
          enableFishIntegration = true;
        };
        fish = {
          enable = true;
          package = pkgs.fish;
          generateCompletions = false;

          shellAbbrs = {
            nixclean = "sudo nix-collect-garbage --delete-older-than 30d";
          };

          inherit (fish) interactiveShellInit;
        };
        direnv = {
          enable = true;
          nix-direnv.enable = true;
          # A cold nix-direnv rebuild on this flake takes about 5s, which is
          # exactly direnv's default warning. Keep the warning useful without
          # printing it on every legitimate rebuild.
          settings.global.warn_timeout = "15s";
        };
        starship = {
          enable = true;
          package = pkgs.starship;
          inherit (starshipConfig) settings transientPrompt;
        };
      };

      hjem.users.${config.username}.files = fish.files;

    };
}
