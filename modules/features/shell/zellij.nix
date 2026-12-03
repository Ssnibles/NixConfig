# Zellij setup.
# Zellij runs in locked mode with a tmux style leader (backtick), one bar row on
# top of every tab, and colours from the active theme. The bar and the leader
# command palette are built from ./zellij-plugin. The KDL files in ./zellij are
# plain templates filled in by ./zellij/_render.nix.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      config,
      ...
    }:
    let
      c = config.theme.colours;
      home = config.users.users.${config.username}.home;
      zellijBin = "${pkgs.zellij}/bin/zellij";
      fishBin = "${pkgs.fish}/bin/fish";

      # Plugin permissions are keyed by absolute path, so the config and the
      # permission file below use the same store paths.
      zellijPlugins = pkgs.pkgsCross.wasi32.rustPlatform.buildRustPackage {
        pname = "zellij-plugins";
        version = "0.1.0";
        src = pkgs.lib.cleanSourceWith {
          src = ./zellij-plugin;
          filter = path: _: builtins.baseNameOf path != "target";
        };
        cargoLock.lockFile = ./zellij-plugin/Cargo.lock;
        nativeBuildInputs = [ pkgs.pkgsCross.wasi32.lld ];
        RUSTFLAGS = "-C linker=wasm-ld";
        doCheck = false;
      };
      zjbar = "${zellijPlugins}/bin/zjbar.wasm";
      zjcmd = "${zellijPlugins}/bin/zjcmd.wasm";

      files = import ./zellij/_render.nix {
        inherit
          c
          home
          zellijBin
          fishBin
          zjbar
          zjcmd
          ;
        yaziBin = "${pkgs.yazi}/bin/yazi";
        setsidBin = "${pkgs.util-linux}/bin/setsid";
        wlCopy = "${pkgs.wl-clipboard}/bin/wl-copy";
      };
    in
    {
      environment.systemPackages = [
        pkgs.zellij
      ];

      hjem.users.${config.username}.files = {
        ".config/zellij/config.kdl" = {
          clobber = true;
          text = files.config;
        };

        # The keymap is a keybind preset. Zellij reads presets from here by
        # default; the settings screen lists and dumps it too.
        ".config/zellij/keybinds/nixos.kdl" = {
          clobber = true;
          text = files.keybinds;
        };

        ".config/zellij/themes/nixos.kdl" = {
          clobber = true;
          text = files.theme;
        };

        ".config/zellij/layouts/minimal.kdl" = {
          clobber = true;
          text = files.layout;
        };

        # Permissions are keyed by plugin path, so seed them for the exact
        # store paths in the config. The file has to be writable for zellij to
        # save later changes, hence the copy instead of a store symlink.
        ".cache/zellij/permissions.kdl" = {
          clobber = true;
          type = "copy";
          permissions = "644";
          text = ''
            "${zjbar}" {
                ReadApplicationState
                RunCommands
            }
            "${zjcmd}" {
                ChangeApplicationState
                ReadApplicationState
                RunCommands
            }
          '';
        };

        # Session picker, like the tmux ta helper.
        ".config/fish/functions/za.fish" = {
          clobber = true;
          text = ''
            function za --description "Attach to (or start) a zellij session"
                if test (count $argv) -gt 0
                    ${zellijBin} attach --create $argv[1]
                    return
                end
                set -l sessions (${zellijBin} list-sessions --short --reverse 2>/dev/null)
                if test -z "$sessions"
                    ${zellijBin}
                    return
                end
                set -l choice (printf '%s\n' $sessions | ${pkgs.fzf}/bin/fzf --prompt='zellij ❯ ' --height=40% --reverse)
                if test -n "$choice"
                    ${zellijBin} attach "$choice"
                end
            end
          '';
        };
      };

      # Zellij aliases. z is left to zoxide.
      programs.fish.shellAliases = {
        zj = "zellij";
        zja = "zellij attach";
        zjl = "zellij list-sessions";
        zjk = "zellij kill-session";
        zjd = "zellij delete-session";
      };
    };
}
