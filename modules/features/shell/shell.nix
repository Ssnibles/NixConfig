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
            build-nixconf = "${config.nixos.configRepo}/build.sh";
          };
        # man and ping are fish functions rather than aliases: both need to fall
        # back to the real utility instead of breaking common invocations.
        sessionVariables = {
          MANPAGER = "sh -c 'col -bx | bat -l man -p'";
          # The ansi theme follows the terminal palette, so bat matches the theme.
          BAT_THEME = "ansi";
          EZA_ICONS_AUTO = "1";
        };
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

          interactiveShellInit = ''
            # Public ntfy.sh topic for the `done` helper. Anyone who knows the
            # name can read it, so it is treated as a secret and read from the
            # decrypted file instead of the Nix store.
            if test -r ${config.sops.secrets.ntfy_done_topic.path}
                set -gx NTFY_DONE_TOPIC (cat ${config.sops.secrets.ntfy_done_topic.path})
            end

            set -gx NTFY_DONE_URL "https://ntfy.ssnibles.xyz"
            if test -r ${config.sops.secrets.ntfy_done_token.path}
                set -gx NTFY_DONE_TOKEN (cat ${config.sops.secrets.ntfy_done_token.path})
            end

            set -gx NTFY_PI_URL "https://ntfy.ssnibles.xyz"
            set -gx NTFY_PI_TOPIC "pi"
            if test -r ${config.sops.secrets.ntfy_pi_token.path}
                set -gx NTFY_PI_TOKEN (cat ${config.sops.secrets.ntfy_pi_token.path})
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
          settings = {
            add_newline = false;

            format = "$username$directory$git_branch$git_status\n$character";
            right_format = "$nix_shell$nodejs$rust$python$battery$cmd_duration";

            character = {
              success_symbol = "[╰──>>](bold green)";
              error_symbol = "[╰──>>](bold red)";
            };

            directory.truncation_length = 3;

            username = {
              show_always = true;
              format = "[$user](bold blue) ";
            };

            git_branch.format = "[$symbol$branch]($style) ";
            git_branch.style = "bold purple";

            git_status = {
              format = "[($all_status$ahead_behind)]($style) ";
              style = "bold yellow";
              conflicted = "×";
              up_to_date = "";
              untracked = "…";
              ahead = "⇡\${count}";
              behind = "⇣\${count}";
              stashed = "\$";
              modified = "!";
              staged = "+";
              renamed = "~";
              deleted = "-";
            };

            cmd_duration = {
              min_time = 2000;
              format = "[ $duration]($style) ";
              style = "bold yellow";
            };

            nodejs = {
              format = "[ v$version]($style) ";
              style = "bold green";
              detect_files = [
                "package.json"
                "node_modules"
              ];
              detect_folders = [ "node_modules" ];
            };

            rust = {
              format = "[ v$version]($style) ";
              style = "bold red";
              detect_files = [ "Cargo.toml" ];
              detect_folders = [ "target" ];
            };

            python = {
              format = "[ v$version]($style) ";
              style = "bold yellow";
              detect_files = [
                "pyproject.toml"
                "requirements.txt"
                ".python-version"
                "setup.py"
                "Pipfile"
              ];
            };

            nix_shell = {
              format = "❄ [$state($name)]($style) ";
              style = "bold blue";
            };

            battery = {
              full_symbol = "●";
              charging_symbol = "↑";
              discharging_symbol = "↓";
              display = [
                {
                  threshold = 20;
                  style = "bold red";
                }
              ];
            };
          };

          transientPrompt = {
            enable = true;
            left = "echo -n '>> '";
            right = "";
          };
        };
      };

      hjem.users.${config.username}.files = {

        ".config/fish/config.fish" = {
          clobber = true;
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
                set -l repo "${config.nixos.configRepo}"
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
                set -l repo "${config.nixos.configRepo}"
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
    };
}
