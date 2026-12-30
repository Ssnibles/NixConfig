# Renders the Zellij permission cache merge script.
{
  pkgs,
  lib,
  home,
  owner,
  permissionSeed,
  zjbar,
  zjcmd,
  zjbarLink,
  zjcmdLink,
}:
let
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
permissionsScript
