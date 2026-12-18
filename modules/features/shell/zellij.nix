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
      c = config.theme.colours;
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
          c
          home
          fishBin
          ;
        zjbar = zjbarLink;
        zjcmd = zjcmdLink;
        wlCopy = "${pkgs.wl-clipboard}/bin/wl-copy";
      };

      owner = "${config.username}:${config.users.users.${config.username}.group}";

      # Zellij keys cached permissions by the absolute wasm path, so every
      # rebuild creates new entries. Merge instead of overwriting the cache so
      # older entries keep working for resurrected sessions. Grant every
      # permission to our trusted plugins so they never prompt.
      permissionLines = lib.concatStringsSep "\n" (
        map (permission: "    ${permission}") [
          "ReadApplicationState"
          "ChangeApplicationState"
          "OpenFiles"
          "RunCommands"
          "OpenTerminalsOrPlugins"
          "WriteToStdin"
          "WebAccess"
          "ReadCliPipes"
          "MessageAndLaunchOtherPlugins"
          "Reconfigure"
          "FullHdAccess"
          "StartWebServer"
          "InterceptInput"
          "ReadPaneContents"
          "RunActionsAsUser"
          "WriteToClipboard"
          "ReadSessionEnvironmentVariables"
        ]
      );

      permissionsScript = pkgs.writeShellScript "zellij-permissions" ''
        set -euo pipefail

        target=${lib.escapeShellArg "${home}/.cache/zellij/permissions.kdl"}
        seed=${lib.escapeShellArg permissionSeed}
        cache=${lib.escapeShellArg "${home}/.cache"}
        dir=$(dirname "$target")
        for path in "$cache" "$dir"; do
          if [ ! -d "$path" ]; then
            ${pkgs.coreutils}/bin/mkdir -p "$path"
            ${pkgs.coreutils}/bin/chown ${lib.escapeShellArg owner} "$path"
          fi
        done

        desired=(
          ${lib.escapeShellArg zjbar}
          ${lib.escapeShellArg zjcmd}
          ${lib.escapeShellArg zjbarLink}
          ${lib.escapeShellArg zjcmdLink}
        )

        # Resurrectable sessions still reference the wasm path from the build
        # that created them.
        for layout in "$dir"/contract_version_*/session_info/*/session-layout.kdl; do
          [ -f "$layout" ] || continue
          while IFS= read -r path; do
            desired+=("$path")
          done < <(${pkgs.gnugrep}/bin/grep -oE 'location="file:[^"]*/zj(bar|cmd)\.wasm"' "$layout" 2>/dev/null \
            | ${pkgs.gnused}/bin/sed -E 's/^location="file:(.*)"$/\1/' || true)
        done

        preserve=()
        existing=()
        if [ -f "$target" ]; then
          while IFS= read -r line || [ -n "$line" ]; do
            if [[ $line =~ ^\"(.*)\"[[:space:]]*\{$ ]]; then
              key="''${BASH_REMATCH[1]}"
              block="$line"$'\n'
              while IFS= read -r inner || [ -n "$inner" ]; do
                block+="$inner"$'\n'
                [ "$inner" = "}" ] && break
              done
              case "$key" in
                */zjbar.wasm|*/zjcmd.wasm) existing+=("$key") ;;
                *) preserve+=("$block") ;;
              esac
            else
              preserve+=("$line"$'\n')
            fi
          done < "$target"
        fi

        tmp="$target.tmp.$$"
        trap 'rm -f "$tmp"' EXIT

        {
          for chunk in "''${preserve[@]}"; do
            printf '%s' "$chunk"
          done
          printf '%s\n' "''${existing[@]}" "''${desired[@]}" \
            | LC_ALL=C ${pkgs.coreutils}/bin/sort -u \
            | while IFS= read -r key; do
                [ -n "$key" ] || continue
                printf '"%s" {\n' "$key"
                printf '%s\n' ${lib.escapeShellArg permissionLines}
                printf '}\n'
              done
        } > "$tmp"

        ${pkgs.coreutils}/bin/chown ${lib.escapeShellArg owner} "$tmp"
        ${pkgs.coreutils}/bin/chmod 644 "$tmp"
        if [ -f "$target" ] && ${pkgs.diffutils}/bin/cmp -s "$tmp" "$target"; then
          rm -f "$tmp"
        else
          ${pkgs.coreutils}/bin/mv -f "$tmp" "$target"
        fi
        ${pkgs.coreutils}/bin/cp -f "$target" "$seed"
        ${pkgs.coreutils}/bin/chown ${lib.escapeShellArg owner} "$seed"
        ${pkgs.coreutils}/bin/chmod 644 "$seed"
        trap - EXIT
      '';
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
