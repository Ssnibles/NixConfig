# Pure shell alias and session variable data.
{ configRepo }:
{
  shellAliases =
    let
      eza = "eza --group-directories-first";
      ezaLong = "${eza} --long --git --time-style=long-iso";
    in
    {
      # eza stands in for ls. Deliberately separate aliases so extra flags
      # can be added without making the short listing noisy.
      ls = eza;
      l = ezaLong;
      ll = "${ezaLong} --all";
      la = "${ezaLong} --all";
      lt = "${ezaLong} --sort=modified --reverse";
      tree = "eza --tree --group-directories-first";

      # bat stands in for cat. Plain style and no pager keep cat semantics.
      cat = "bat --style=plain --paging=never";

      # Flags differ from the originals in places, so `command <tool>` is
      # the escape hatch when a real GNU utility is needed.
      grep = "rg";
      find = "fd";
      du = "dust";
      df = "duf";
      ps = "procs";
      diff = "difft";
      xxd = "hexyl";

      j = "jj";
      jl = "jj log";
      jd = "jj diff";
      js = "jj status";
      jc = "jj commit";
      jn = "jj new";
      je = "jj edit";
      jb = "jj bookmark";
      jp = "jj git push";
      jf = "jj git fetch";
      jup = "jj new 'trunk()'";
      jpull = "jj git fetch && jj new 'trunk()'";
      n = "nvim";
      imv = "imv-dir";
      build-nixconf = "${configRepo}/build.sh";
    };

  sessionVariables = {
    MANPAGER = "sh -c 'col -bx | bat -l man -p'";
    # The ansi theme follows the terminal palette, so bat matches the theme.
    BAT_THEME = "ansi";
    EZA_ICONS_AUTO = "1";
  };
}
