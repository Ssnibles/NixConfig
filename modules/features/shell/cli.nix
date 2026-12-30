# Command line tools, Git, and Jujutsu.
{ inputs, ... }:
{
  flake.nixosModules.shared =
    {
      pkgs,
      config,
      ...
    }:
    {
      # Provides command-not-found suggestions and nix-locate.
      imports = [
        inputs.nix-index-database.nixosModules.default
      ];

      config = {
        # Rust rewrites of the coreutils sit next to the tools they replace:
        # eza for ls, bat for cat, fd for find, rg for grep, dust for du,
        # duf for df, procs for ps, and hexyl for xxd.
        environment.systemPackages = with pkgs; [
          bat
          btop
          chafa # Terminal image viewer with Sixel support.
          choose # cut and awk field picking.
          difftastic # Structural diff, also installed as difft.
          duf
          dust
          microfetch
          # Store and generation inspection. graphviz renders nix-du output.
          graphviz
          nix-du
          nix-tree
          nvd
          eza
          fd
          file
          fzf
          gh
          gh-dash
          gping
          hexyl
          libnotify
          libsecret
          ouch # One command for tar, zip, and the rest.
          procs
          ripgrep
          sd
          tealdeer # tldr pages, used as a man front end.
          usbutils
          viddy # watch with history and diffs.
          wget
          zip
          unzip
        ];

        programs = {
          git.enable = true;

          gnupg.agent = {
            enable = true;
            enableSSHSupport = true;
          };

          nix-index.package =
            inputs.nix-index-database.packages.${pkgs.stdenv.hostPlatform.system}.nix-index-with-small-db;
        };

        hjem.users.${config.username}.files = import ./cli/_config.nix {
          colours = config.theme.colours;
        };

      };
    };
}
