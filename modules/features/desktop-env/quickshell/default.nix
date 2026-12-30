# Quickshell.
{ self, ... }:
{
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.quickshell;
      renderColours = import ./_colours-qml.nix { inherit lib; };
    in
    {
      options.features.quickshell.enable = lib.mkEnableOption "the Quickshell UI engine (bars, command centre, lock screen, notifications)";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = with pkgs; [
          # Sonora caches cover art as WebP, which qtbase cannot decode on its
          # own. Adding the plugin to buildInputs would change the derivation
          # and rebuild quickshell from source, so extend the plugin path of
          # the cached binary instead.
          (runCommand "quickshell-with-imageformats" { nativeBuildInputs = [ makeWrapper ]; } ''
            mkdir -p $out/share
            cp -r ${quickshell}/share/applications ${quickshell}/share/icons $out/share/
            makeWrapper ${lib.getExe quickshell} $out/bin/quickshell \
              --prefix QT_PLUGIN_PATH : ${qt6.qtimageformats}/lib/qt-6/plugins
          '')
          # Crops the frozen frame in qs-screenshot.
          imagemagick
          # Exposed as a package so the overlay never depends on PATH alone.
          self.packages.${pkgs.stdenv.hostPlatform.system}.qs-screenshot

          # Restart helper. A script rather than an inline command because
          # keybinds and pet entries run through `sh -c`, so their own command
          # line holds "quickshell" and pkill would kill the wrapper first.
          (writeShellScriptBin "qs-restart" ''
            set -eu

            # Nothing to kill still leaves a fresh instance behind, so a failed
            # match is not an error. Wait for the old process to exit so the
            # replacement can claim the notification service name cleanly.
            ${pkgs.procps}/bin/pkill -f quickshell || true
            tries=0
            while ${pkgs.procps}/bin/pgrep -f quickshell >/dev/null 2>&1 && [ "$tries" -lt 40 ]; do
              ${pkgs.coreutils}/bin/sleep 0.05
              tries=$((tries + 1))
            done
            shell_bin=$(command -v quickshell)
            unit="quickshell-$(${pkgs.coreutils}/bin/date +%s)-$$"
            # Run under a transient service so stopping the caller (for example
            # swaybg during a switch) does not kill the new shell with its cgroup.
            ${pkgs.systemd}/bin/systemd-run --user --quiet \
              --unit="$unit" --collect \
              --property=StandardOutput=null \
              --property=StandardError=null \
              --property=Restart=no \
              --setenv=QT_QPA_PLATFORM=wayland \
              "$shell_bin"
          '')
        ];

        hjem.users."${config.username}" = {
          files = {
            ".config/quickshell/Colours.qml" = {
              text = renderColours {
                colours = config.theme.colours;
                roles = config.theme.roles;
                fonts = config.theme.fonts;
              };
            };
          };
        };

        # Link the QML files into ~/.config/quickshell. Only links back into the
        # source tree are pruned, so the Hjem managed Colours.qml is left alone.
        nixos.liveLinks.quickshellConfig = {
          source = "${config.nixos.configRepo}/modules/features/desktop-env/quickshell/config";
          target = ".config/quickshell";
          contents = true;
        };
      };
    };
}
