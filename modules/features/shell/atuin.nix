# Atuin shell history.
# History syncs with the self-hosted server. The sync key and session live in
# ~/.atuin/data, created by `atuin register` or `atuin login`; they are not
# managed here because they are per-machine secrets. The search theme follows
# the active palette.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      config,
      ...
    }:
    {
      environment.systemPackages = [ pkgs.atuin ];

      # Atuin binds Up and Ctrl-R. Fish sources conf.d snippets before the
      # system config, so Atuin loads after fzf-fish and takes Ctrl-R over.
      # AI is disabled because its `?` binding would swallow a bare question
      # mark at an empty prompt, and no AI provider is configured.
      programs.fish.interactiveShellInit = ''
        atuin init fish --disable-ai | source
      '';

      hjem.users.${config.username}.files = import ./atuin/_config.nix {
        colours = config.theme.colours;
        theme = config.theme.active;
      };
    };
}
