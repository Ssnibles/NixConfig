_: {
  flake.nixosModules.shared =
    {
      pkgs,
      config,
      inputs,
      ...
    }:
    let
      pet = inputs.pet.packages.${pkgs.stdenv.hostPlatform.system}.default;

      toml = pkgs.formats.toml { };

      # pet rewrites the snippet file with a temp file and a rename, which
      # would replace a symlink. Point it at the checkout instead, so `pet new`
      # and hand edits both land in the repository without a rebuild.
      snippetFile = "${config.nixos.configRepo}/modules/features/shell/pet/snippet.toml";

      configFile = toml.generate "pet-config.toml" {
        General = {
          SnippetFile = snippetFile;
          Editor = "nvim";
          Column = 40;
          Backend = "gist";
          Color = true;
        };
        Gist.FileName = "pet-snippet.toml";
        GitLab = {
          FileName = "pet-snippet.toml";
          Visibility = "private";
        };
        GHEGist.FileName = "pet-snippet.toml";
      };
    in
    {
      environment.systemPackages = [ pet ];

      hjem.users."${config.username}".files.".config/pet/config.toml".source = configFile;
    };
}
