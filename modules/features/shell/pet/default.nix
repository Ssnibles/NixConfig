_: {
  flake.nixosModules.shared =
    {
      pkgs,
      config,
      inputs,
      ...
    }:
    let
      inherit (pkgs) lib;

      home = config.users.users.${config.username}.home;
      petDir = "${home}/.config/pet";

      pet = inputs.pet.packages.${pkgs.stdenv.hostPlatform.system}.default;

      # Snippets stay declarative in Nix and land in a read-only snippet
      # directory. The main file is left for `pet new`, so ad-hoc snippets
      # still work without editing the module.
      mk = description: command: tag: {
        inherit
          description
          command
          tag
          ;
      };

      # Backup targets live here so the restic snippets share one default.
      # Point these at the bucket once it exists.
      resticRepo = "sftp:admin@192.168.0.223:/srv/restic/desktop";
      bucketRepo = "s3:https://s3.eu-central-003.backblazeb2.com/my-backups";

      snippetData = import ./_snippets.nix {
        inherit mk;
        repo = config.nixos.configRepo;
        inherit resticRepo bucketRepo;
      };

      allSnippets = snippetData.core ++ lib.concatLists (lib.attrValues snippetData.snippets);

      toml = pkgs.formats.toml { };

      configFile = toml.generate "pet-config.toml" {
        General = {
          SnippetFile = "${petDir}/snippet.toml";
          SnippetDirs = [ "${petDir}/snippets.d" ];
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

      snippetsFile = toml.generate "pet-snippets.toml" {
        Snippets = map (s: {
          Description = s.description;
          Command = s.command;
          Tag = s.tag;
          Output = "";
        }) allSnippets;
      };
    in
    {
      environment.systemPackages = [ pet ];

      # The declarative snippets are read-only; the main file has to exist and
      # be writable before `pet new` or `pet edit` can use it.
      systemd.tmpfiles.rules = [
        "d ${petDir} 0700 ${config.username} users -"
        "d ${petDir}/snippets.d 0700 ${config.username} users -"
        "f ${petDir}/snippet.toml 0600 ${config.username} users -"
      ];

      hjem.users."${config.username}".files = {
        ".config/pet/config.toml" = {
          clobber = true;
          source = configFile;
        };
        ".config/pet/snippets.d/declarative.toml" = {
          clobber = true;
          source = snippetsFile;
        };
      };
    };
}
