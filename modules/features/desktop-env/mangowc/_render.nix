# Pure Mango package wrapping, session and portal chooser rendering.
{
  pkgs,
  inputs,
  home,
  vicinaeEnabled,
  accent,
  border,
}:
let
  # Mango is the pinned upstream session. Mango Local is built from the
  # local checkout and only exposed when features.mangowc.local is on.
  #
  # The scenefx patch fixes broken borders on the NVIDIA driver. Remove it
  # when the upstream fix is released.
  patchScenefx =
    scenefx:
    scenefx.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (oldAttrs: {
      postPatch = (oldAttrs.postPatch or "") + ''
        substituteInPlace render/egl.c \
          --replace-fail 'attribs[atti++] = 2;' 'attribs[atti++] = 3;'
        substituteInPlace render/fx_renderer/shaders.c \
          --replace-fail 'glShaderSource(shader, 1, &src, NULL);' \
            'const char *prefix = (type == GL_FRAGMENT_SHADER) ? "#ifndef GL_FRAGMENT_PRECISION_HIGH\n#define GL_FRAGMENT_PRECISION_HIGH 1\n#endif\n" : ""; const GLchar *sources[] = { prefix, src }; glShaderSource(shader, 2, sources, NULL);'
      '';
    });

  # Scenefx's scene API changes between revisions, so each mango build has
  # to use the scenefx revision its own input pins rather than a shared one.
  mangoRemote = inputs.mangowc.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
    scenefx = patchScenefx inputs.mangowc.inputs.scenefx;
  };

  # Local development build from the checked-in input.
  mangoLocalBase = inputs.mangowc-local.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
    scenefx = patchScenefx inputs.mangowc-local.inputs.scenefx;
  };

  # Prefer a freshly built binary in ~/mango/result at runtime, so a local
  # change only needs nix build and a session restart. Fall back to the
  # packaged binary and log when no local build is present.
  mangoDev = pkgs.symlinkJoin {
    name = "mango-dev";
    paths = [ mangoLocalBase ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrap_mango() {
        local bin="$1"
        rm "$out/bin/$bin"
        makeWrapper ${mangoLocalBase}/bin/$bin "$out/bin/$bin" \
          --run 'if [ -x ${home}/mango/result/bin/'"$bin"' ]; then exec ${home}/mango/result/bin/'"$bin"' "$@"; fi
                 mkdir -p "''${XDG_CACHE_HOME:-$HOME/.cache}"
                 echo "[mango-dev] $(date +%Y-%m-%d_%H:%M:%S) local build missing, using packaged '"$bin"'" >> "''${XDG_CACHE_HOME:-$HOME/.cache}/mango-dev.log"'
      }
      wrap_mango mango
      if [ -f "$out/bin/mmsg" ]; then
        wrap_mango mmsg
      fi
    '';
    meta.mainProgram = "mango";
  };

  # A separate login entry for Mango Local. It runs the dev wrapper and
  # puts its bin directory first so mmsg also comes from the local build.
  mangoLocalSession =
    (pkgs.runCommand "mango-local-session" { } ''
      mkdir -p $out/bin $out/share/wayland-sessions

      cat > $out/bin/mango-local <<'EOF'
      #!${pkgs.runtimeShell}
      export PATH=${mangoDev}/bin:$PATH
      exec ${mangoDev}/bin/mango "$@"
      EOF
      chmod +x $out/bin/mango-local

      cat > $out/share/wayland-sessions/mango-local.desktop <<EOF
      [Desktop Entry]
      Name=Mango Local
      Comment=Mango compositor (local development build)
      Exec=$out/bin/mango-local
      TryExec=$out/bin/mango-local
      Icon=mango
      DesktopNames=mango;wlroots
      Type=Application
      EOF
    '')
    // {
      providedSessions = [ "mango-local" ];
    };

  # Prefer Vicinae when it is enabled, otherwise fall back to the
  # lightweight Wayland dmenu from fuzzel. The chosen command is inserted
  # into the script so the other package is not pulled into the closure.
  chooser =
    if vicinaeEnabled then
      "printf '%s\\n' \"$input\" | ${pkgs.vicinae}/bin/vicinae dmenu -f data -n 'Share screen' -p 'Pick a screen or window'"
    else
      "printf '%s\\n' \"$input\" | ${pkgs.fuzzel}/bin/fuzzel --dmenu --prompt='Share screen'";

  # Vesktop opens three portal sessions for one share. Cache the choice for
  # a short time so the picker only appears once, unless the source list
  # changes.
  screencastChooser = pkgs.writeShellScript "wlr-screencast-chooser" ''
    cache="''${XDG_RUNTIME_DIR:-/tmp}/wlr-screencast-choice"
    input=$(${pkgs.coreutils}/bin/cat)

    if [ -f "$cache" ] && [ -n "$(${pkgs.findutils}/bin/find "$cache" -newermt '-30 seconds' 2>/dev/null)" ]; then
      cached=$(${pkgs.coreutils}/bin/cat "$cache")
      if printf '%s\n' "$input" | ${pkgs.gnugrep}/bin/grep -qxF -- "$cached"; then
        printf '%s\n' "$cached"
        exit 0
      fi
    fi

    choice=$(${chooser})
    if [ -n "$choice" ]; then
      printf '%s\n' "$choice" > "$cache"
      printf '%s\n' "$choice"
    fi
  '';

  coloursToml = ''
    [global]
    focus_color = 0x${accent}ff
    border_color = 0x${border}ff
  '';
in
{
  inherit
    mangoDev
    mangoLocalSession
    mangoRemote
    screencastChooser
    coloursToml
    ;
}
