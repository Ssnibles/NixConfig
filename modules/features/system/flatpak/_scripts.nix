# Pure Flatpak bundle installer scripts.
{
  pkgs,
  lib,
  bundles,
}:
let
  bundleArgs = lib.concatMap (
    appId:
    let
      bundle = bundles.${appId};
    in
    [
      appId
      bundle.owner
      bundle.repo
      bundle.asset
      (if bundle.checksums == null then "" else bundle.checksums)
    ]
  ) (lib.attrNames bundles);

  bundleInstaller = pkgs.writeShellApplication {
    name = "flatpak-bundles";
    runtimeInputs = with pkgs; [
      coreutils
      curl
      flatpak
      gawk
      gtk3
    ];
    text = ''
      ${builtins.readFile ./bundles.sh}

      main ${lib.concatMapStringsSep " " lib.escapeShellArg bundleArgs}
    '';
  };

  waitForFlathub = pkgs.writeShellApplication {
    name = "flatpak-wait-for-flathub";
    runtimeInputs = with pkgs; [
      coreutils
      curl
    ];
    text = ''
      deadline=$((SECONDS + 120))
      while ! curl --fail --silent --location --head --max-time 10 --output /dev/null https://dl.flathub.org/repo/summary.idx; do
        if ((SECONDS >= deadline)); then
          printf 'flatpak-managed-install-timer: Flathub is unreachable after 120s; skipping until next timer run\n'
          exit 1
        fi
        sleep 5
      done
    '';
  };
in
{
  inherit bundleInstaller waitForFlathub;
}
