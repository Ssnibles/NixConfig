# Pure fish shell configuration rendering.
{
  colours,
  configRepo,
  ntfyDoneTopic,
  ntfyDoneToken,
  ntfyPiToken,
}:
let
  c = colours;
in
{
  interactiveShellInit = ''
    # Public ntfy.sh topic for the `done` helper. Anyone who knows the
    # name can read it, so it is treated as a secret and read from the
    # decrypted file instead of the Nix store.
    if test -r ${ntfyDoneTopic}
        set -gx NTFY_DONE_TOPIC (cat ${ntfyDoneTopic})
    end

    set -gx NTFY_DONE_URL "https://ntfy.ssnibles.xyz"
    if test -r ${ntfyDoneToken}
        set -gx NTFY_DONE_TOKEN (cat ${ntfyDoneToken})
    end

    set -gx NTFY_PI_URL "https://ntfy.ssnibles.xyz"
    set -gx NTFY_PI_TOPIC "pi"
    if test -r ${ntfyPiToken}
        set -gx NTFY_PI_TOKEN (cat ${ntfyPiToken})
    end

    # Greeting: a Wooper sprite. fish runs a fish_greeting function in
    # place of the greeting variable.
    function fish_greeting
        pokeget wooper --hide-name
    end

    stty -ixon 2>/dev/null

    # `!!` anywhere on the line expands to the last command. shellAbbrs
    # cannot set a position or a function, so it is done by hand here.
    abbr -a '!!' --position anywhere --function last_history_item

    # Snippet picker.
    bind \cp pet-select
    bind -M insert \cp pet-select

    # Alt+Z opens the zoxide directory picker.
    bind \ez zi
    bind -M insert \ez zi

    # Ctrl+L clears the screen and redraws the prompt.
    bind \cl 'clear; commandline -f repaint'

    # Ctrl+Backspace deletes the previous word.
    bind \c_ backward-kill-word
    bind \e\[127\;5u backward-kill-word
    bind \e\[8\;5u backward-kill-word

    any-nix-shell fish | source
  '';

  files = {

    ".config/fish/config.fish" = {
      text = ''
        set -g fish_color_autosuggestion '#${c.fgDim}'
        set -g fish_color_comment '#${c.bgSubtle}'

        set -gx FZF_DEFAULT_OPTS "
          --height=60%
          --layout=reverse
          --info=inline-right
          --prompt=\"❯ \"
          --pointer=\"▶\"
          --marker=\"✓\"
          --bind=ctrl-/:toggle-preview
          --bind=ctrl-j:down,ctrl-k:up
          --bind=ctrl-f:page-down,ctrl-b:page-up
          --bind=ctrl-a:select-all,ctrl-d:deselect-all
          --bind=ctrl-y:accept
          --cycle
          --no-mouse
          --color=fg:#${c.fg},bg:#${c.bg},hl:#${c.accent}
          --color=fg+:#${c.fg},bg+:#${c.bgSubtle},hl+:#${c.accent}
          --color=info:#${c.purple},prompt:#${c.accent},pointer:#${c.accent}
          --color=marker:#${c.green},spinner:#${c.purple},header:#${c.fgMid}
          --color=border:#${c.fgMid}
          --color=selected-bg:#${c.bgSubtle},selected-fg:#${c.fg}
          --color=gutter:#${c.bg}
          --preview-window=right:50%:wrap:border-line
          --preview='
            if test -f {}
              if file --mime-type {} | grep -q image/
                chafa --format=sixel --size=\"\$FZF_PREVIEW_COLUMNS\"x\"\$FZF_PREVIEW_LINES\" {}
              else
                bat --style=numbers --color=always --line-range :500 --wrap=auto {}
              end
            else if test -d {}
              eza --long --all --git --group-directories-first --color=always {}
            else
              echo {} | bat --language=bash --style=plain --color=always --wrap=auto --terminal-width=\"\$FZF_PREVIEW_COLUMNS\"
            end
          '
          "

        # fd respects .gitignore, so ignored build output never reaches the
        # list fzf has to sort and match. The flags here are the ones the
        # file picker wants: files only, hidden included, .git excluded.
        set -gx FZF_DEFAULT_COMMAND 'fd --type f --hidden --exclude .git --strip-cwd-prefix'

        # Rank matches in the trailing path component first, which suits the
        # file picker better than fzf's generic scheme.
        set -g fzf_directory_opts --scheme=path
      '';
    };

    # Fish helper functions
    ".config/fish/functions/y.fish" = {
      text = ''
        function y --description "Browse with yazi, then cd into the last directory"
            set -l tmp (mktemp -t yazi-cwd.XXXXXX)
            command yazi $argv --cwd-file="$tmp"
            set cwd (command cat -- "$tmp")
            if test -n "$cwd"; and test "$cwd" != "$PWD"
                builtin cd -- "$cwd"
            end
            rm -f -- "$tmp"
        end
      '';
    };

    ".config/fish/functions/mkcd.fish" = {
      text = ''
        function mkcd --description "Create a directory and cd into it"
            if test (count $argv) -ne 1
                echo "usage: mkcd <dir>" >&2
                return 1
            end
            command mkdir -p $argv[1]
            cd $argv[1]
        end
      '';
    };

    # Notify the phone after a long command. `; done` runs it whatever the
    # previous command returned.
    ".config/fish/functions/done.fish" = {
      text = ''
        function done --description "Send an ntfy notification about the previous command"
            set -l last_status $status
            set -l args --status $last_status
            if set -q CMD_DURATION
                set -a args --duration $CMD_DURATION
            end
            command ntfy-done $args $argv
        end
      '';
    };

    ".config/fish/functions/last_history_item.fish" = {
      text = ''
        function last_history_item --description "Print the last command, for the !! abbreviation"
            echo $history[1]
        end
      '';
    };

    ".config/fish/functions/nixconf.fish" = {
      text = ''
        function nixconf --description "Jump to NixConfig and show repo status"
            set -l repo "${configRepo}"
            if test -d "$repo"
                cd "$repo"
                jj log --limit 5
            else
                echo "NixConfig not found at $repo" >&2
                return 1
            end
        end
      '';
    };

    ".config/fish/functions/nixup.fish" = {
      text = ''
        function nixup --description "Update NixOS configuration and rebuild"
            set -l repo "${configRepo}"
            if test -d "$repo"
                cd "$repo"
                jj git fetch
                set -l overrides
                if test -d "$HOME/mango/.git"
                    set -a overrides --override-input mangowc-local "git+file://$HOME/mango"
                end
                if test -d "$HOME/ytplay/.git"
                    set -a overrides --override-input ytplay "git+file://$HOME/ytplay"
                end
                if test -d "$HOME/Projects/pet/.git"
                    set -a overrides --override-input pet "git+file://$HOME/Projects/pet"
                end
                if test (count $overrides) -gt 0
                    nh os switch -- $overrides
                else
                    nh os switch
                end
            else
                echo "NixConfig not found at $repo" >&2
                return 1
            end
        end
      '';
    };

    # The function is defined here. The key binding is set below.
    ".config/fish/functions/pet-select.fish" = {
      text = ''
        function pet-select --description "Fuzzy search snippets and insert into command line"
            set -l command (pet search --query (commandline -b) | string collect)
            if test -n "$command"
                commandline -r -- $command
            end
            commandline -f repaint
        end
      '';
    };

    ".config/fish/functions/man.fish" = {
      text = ''
        function man --description "Show a tldr page, falling back to the real man page"
            tldr -q $argv 2>/dev/null
            or command man $argv
        end
      '';
    };

    ".config/fish/functions/ping.fish" = {
      text = ''
        function ping --description "Graph pings with gping, keeping ping's own flags"
            # gping reads -c as a colour and has no timeout or interval
            # flags, so hand those invocations to the real ping.
            if string match -qr -- '^-(c|W|w|i|I|s|t|n|q)' $argv
                command ping $argv
            else
                gping $argv
            end
        end
      '';
    };
  };
}
