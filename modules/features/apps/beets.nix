# Beets music library manager.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.beets;
      renderConfig = import ./beets/_config.nix;
      beetsConfig = renderConfig {
        inherit (cfg) directory convertDest;
      };
    in
    {
      options.features.beets = {
        enable = lib.mkEnableOption "beets music library management";

        directory = lib.mkOption {
          type = lib.types.str;
          default = "~/Music";
          description = "Folder that holds the organised music library.";
        };

        convertDest = lib.mkOption {
          type = lib.types.str;
          default = "~/Music-converted";
          description = ''
            Folder that holds converted copies. Keep it outside the library
            directory so beets does not import the copies as duplicates.
          '';
        };
      };

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [
          pkgs.beets
          pkgs.opus-tools
          # badfiles shells out to mp3val for MP3s and flac for FLACs.
          pkgs.mp3val
          # split-genres needs metaflac, and replaygain uses ffmpeg.
          pkgs.flac
          pkgs.ffmpeg
          # Split one GENRE value holding "A, B" into separate values. Beets
          # writes a single genre per file, so this only repairs tags that
          # came from another tagger.
          (pkgs.writeShellScriptBin "split-genres" ''
            set -euo pipefail
            root="''${1:-${cfg.directory}}"
            case "$root" in
              "~"*) root="$HOME''${root#\~}" ;;
            esac
            if [ ! -d "$root" ]; then
              echo "split-genres: no such directory: $root" >&2
              exit 1
            fi
            changed=0

            while IFS= read -r -d "" f; do
              before=$(metaflac --list --block-type=VORBIS_COMMENT "$f" |
                sed -n 's/^ *comment\[[0-9]*\]: GENRE=//p')
              [ -n "$before" ] || continue

              parts=$(printf '%s\n' "$before" | tr ',' '\n' |
                sed 's/^ *//; s/ *$//' | awk 'NF && !seen[$0]++')
              [ "$parts" = "$before" ] && continue

              set -- --remove-tag=GENRE
              while IFS= read -r g; do
                [ -n "$g" ] && set -- "$@" "--set-tag=GENRE=$g"
              done <<<"$parts"
              metaflac "$@" "$f"
              changed=$((changed + 1))
            done < <(find "$root" -name '*.flac' -print0)

            printf 'genres split in %s files\n' "$changed"
          '')
        ];

        hjem.users.${config.username}.files.".config/beets/config.yaml".text = beetsConfig;
      };
    };
}
