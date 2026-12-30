# Zellij setup.
# Zellij runs in locked mode with a tmux style leader (backtick), one bar row on
# top of every tab, and colours from the active theme. The bar and the leader
# command palette are built from ./zellij-plugin. The KDL files in ./zellij are
# plain templates filled in by ./zellij/_render.nix.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      templateValues = config.theme.templateValues;
      home = config.users.users.${config.username}.home;
      zellijBin = "${pkgs.zellij}/bin/zellij";
      fishBin = "${pkgs.fish}/bin/fish";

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

      # Saved session layouts store plugin locations. A stable path keeps a
      # resurrected session loading the current build instead of a store path
      # that may have been garbage collected.
      pluginDir = "${home}/.local/share/zellij/plugins";
      zjbarLink = "${pluginDir}/zjbar.wasm";
      zjcmdLink = "${pluginDir}/zjcmd.wasm";

      # Hjem keeps the activation copy in its manifest. Pointing that entry at
      # a mutable seed lets an older manifest migrate to the merged cache
      # without failing on the modified file.
      permissionSeed = "${home}/.cache/zellij/permissions.seed";

      files = import ./zellij/_render.nix {
        inherit
          templateValues
          home
          fishBin
          ;
        zjbar = zjbarLink;
        zjcmd = zjcmdLink;
        wlCopy = "${pkgs.wl-clipboard}/bin/wl-copy";
      };

      owner = "${config.username}:${config.users.users.${config.username}.group}";

      permissionsScript = import ./zellij/_permissions.nix {
        inherit
          pkgs
          lib
          home
          owner
          permissionSeed
          zjbar
          zjcmd
          zjbarLink
          zjcmdLink
          ;
      };
    in
    {
      environment.systemPackages = [
        pkgs.zellij
      ];

      hjem.users.${config.username}.files = {
        ".config/zellij/config.kdl" = {
          text = files.config;
        };

        # The keymap is a keybind preset. Zellij reads presets from here by
        # default; the settings screen lists and dumps it too.
        ".config/zellij/keybinds/nixos.kdl" = {
          text = files.keybinds;
        };

        ".config/zellij/themes/nixos.kdl" = {
          text = files.theme;
        };

        ".config/zellij/layouts/minimal.kdl" = {
          text = files.layout;
        };

        ".local/share/zellij/plugins/zjbar.wasm".source = zjbar;
        ".local/share/zellij/plugins/zjcmd.wasm".source = zjcmd;

        ".cache/zellij/permissions.kdl" = {
          type = "copy";
          source = permissionSeed;
          permissions = "644";
        };

        # Session picker, like the tmux ta helper.
        ".config/fish/functions/za.fish" = {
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

      # Merge zellij's permission cache on activation instead of copying a
      # fixed file, so entries written by zellij survive rebuilds.
      system.activationScripts.zellijPermissions = ''
        ${permissionsScript}
      '';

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
