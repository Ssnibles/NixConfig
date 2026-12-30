# Pure CLI tool configuration files.
{ colours }:
{
  ".config/git/config-uni" = {
    text = ''
      [user]
        name = jb878
        email = jb878@students.waikato.ac.nz
    '';
  };

  ".gitconfig" = {
    text = ''
      [user]
        name = Ssnibles
        email = joshua.breite@gmail.com

      [includeIf "gitdir/i:~/StudioProjects/"]
        path = ~/.config/git/config-uni

      [includeIf "gitdir/i:~/AndroidStudioProjects/"]
        path = ~/.config/git/config-uni
    '';
  };

  # tealdeer has no pages cached on a fresh system, so fetch them on
  # first use instead of failing with "Page cache not found".
  ".config/tealdeer/config.toml" = {
    text = ''
      [updates]
      auto_update = true
    '';
  };

  # Jujutsu reads its global config from ~/.config/jj/config.toml.
  # Per-repository identity is set with jj config set --repo.
  ".config/jj/config.toml" = {
    text = ''
      [user]
      name = "Ssnibles"
      email = "joshua.breite@gmail.com"

      [ui]
      editor = "nvim"
      default-command = "log"
      pager = { command = ["less", "-FRX"], env = {} }
      diff-editor = ":builtin"

      [snapshot]
      max-new-file-size = "10MiB"

      [git]
      # Create local bookmarks when remote branches are tracked.
      auto-track-bookmarks = true

      [revsets]
      # Keep jj log fast and focused on trunk, bookmarks, and recent work.
      log = "present(@) | ancestors(immutable_heads().., 2) | present(trunk())"

      [aliases]
      pull = ["git", "fetch"]
      up = ["new", "trunk()"]
      # Shortcuts.
      l = ["log"]
      d = ["diff"]
      s = ["status"]
    '';
  };

  # jjui uses bright black for both dimmed text and selected
  # backgrounds, which can be hard to read against the terminal palette.
  # Set both cases explicitly.
  ".config/jjui/config.toml" = {
    text =
      let
        c = colours;
      in
      ''
        [colors]
        # Dimmed text. fgDim is a readable muted grey.
        "revset completion dimmed"         = { fg = "#${c.fgDim}" }
        "revset completion selected dimmed" = { fg = "#${c.fgDim}" }
        "revisions details selected dimmed" = { fg = "#${c.fgDim}" }
        "picker dimmed"                    = { fg = "#${c.fgDim}" }
        "confirmation dimmed"              = { fg = "#${c.fgDim}" }

        # Selection backgrounds. bgSubtle is a subtle surface.
        "revisions details selected"       = { bg = "#${c.bgSubtle}", bold = true }
        "revset completion selected"       = { bg = "#${c.bgSubtle}", bold = true }
        "picker selected"                  = { bg = "#${c.bgSubtle}", bold = true }
        "menu selected"                    = { bg = "#${c.bgSubtle}", bold = true }
        "confirmation selected"            = { bg = "#${c.bgSubtle}", bold = true }
      '';
  };
}
