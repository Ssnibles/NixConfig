# Pure Pi bundled skill package builders.
{ pkgs }:
let
  # Typst packages used by the shared theme. Pinning them lets the skill
  # examples compile offline during the build.
  typstPreviewPackages = pkgs.runCommand "pi-skill-typst-packages" { } ''
    mkdir -p $out/preview
    extract() {
      mkdir -p "$out/preview/$2/$3"
      tar -xzf "$1" -C "$out/preview/$2/$3"
    }
    extract ${
      pkgs.fetchurl {
        url = "https://packages.typst.org/preview/cetz-0.5.2.tar.gz";
        sha256 = "0gzjj9r1kh88awdpf6cpvg5a116jj6kfy4ascrp4rq2a26889kvp";
      }
    } cetz 0.5.2
    extract ${
      pkgs.fetchurl {
        url = "https://packages.typst.org/preview/oxifmt-1.0.0.tar.gz";
        sha256 = "0ksrb7ysd3m9bxv10mwf67wmy8m4c1rkrc5j7kn405yhibya25vx";
      }
    } oxifmt 1.0.0
    extract ${
      pkgs.fetchurl {
        url = "https://packages.typst.org/preview/zap-0.6.0.tar.gz";
        sha256 = "1682mh2rzxcf20dsazyvjjwignc49dg4h94swdj0gvy4lh4g9b9f";
      }
    } zap 0.6.0
    extract ${
      pkgs.fetchurl {
        url = "https://packages.typst.org/preview/mmdr-0.2.2.tar.gz";
        sha256 = "11nck1gxsdlsccy8j362d84pnrxs16r92h90jqws4sdjm3l58yz8";
      }
    } mmdr 0.2.2

    # Fail if a package layout changes.
    for pkg in cetz/0.5.2 oxifmt/1.0.0 zap/0.6.0 mmdr/0.2.2; do
      test -f "$out/preview/$pkg/typst.toml" || {
        echo "typst package $pkg missing its typst.toml" >&2
        exit 1
      }
    done
  '';

  # Bundle a skill, check its SKILL.md, and compile its examples. A broken
  # example or a bad skill fails the build.
  mkSkill =
    name: src:
    pkgs.runCommand "pi-skill-${name}"
      {
        nativeBuildInputs = [ pkgs.typst ];
      }
      ''
        mkdir -p $out
        cp -r ${src}/. $out/
        export HOME=$(mktemp -d)
        export XDG_CACHE_HOME=$HOME/.cache
        bash ${./pi-agent/skills/check-skills.sh} \
          $out --expect ${name} --compile \
          --max-bytes 16000 --max-description 200 \
          --theme ${../../packages/uni-notes/theme.typ} \
          --package-path ${typstPreviewPackages} \
          --font-path ${pkgs.dejavu_fonts}/share/fonts/truetype
      '';

  # The Typst snippet skill. The LuaSnip source lives in the Neovim config,
  # so copy it in at build time to keep the skill in sync.
  typstSnippetsSkill =
    pkgs.runCommand "pi-skill-typst-snippets"
      {
        nativeBuildInputs = [ pkgs.typst ];
      }
      ''
        mkdir -p $out/references
        install -m 0444 ${./pi-agent/skills/typst-snippets/SKILL.md} $out/SKILL.md
        install -m 0444 ${./pi-agent/skills/typst-snippets/references/document-conventions.md} $out/references/document-conventions.md
        install -m 0444 ${./pi-agent/skills/typst-snippets/references/diagrams.md} $out/references/diagrams.md
        install -m 0444 ${./pi-agent/skills/typst-snippets/references/math.md} $out/references/math.md
        install -m 0444 ${./pi-agent/skills/typst-snippets/references/page-preamble.typ} $out/references/page-preamble.typ
        install -m 0444 ${./pi-agent/skills/typst-snippets/references/components.md} $out/references/components.md
        install -m 0444 ${../../packages/uni-notes/theme.typ} $out/references/theme.typ
        install -m 0444 ${./pi-agent/skills/typst-snippets/references/example.typ} $out/references/example.typ
        install -m 0444 ${../nvim-src/snippets/typst.lua} $out/references/typst.lua

        # Fail if the theme, page snippet, and page-preamble.typ drift.
        bash ${./pi-agent/skills/typst-snippets/check-sync.sh} $out/references

        # Check the skill frontmatter, its size budget, and that the golden
        # example still compiles against the bundled theme.
        bash ${./pi-agent/skills/check-skills.sh} $out --expect typst-snippets \
          --max-bytes 16000 --max-description 200 \
          --compile --theme $out/references/theme.typ \
          --package-path ${typstPreviewPackages} \
          --font-path ${pkgs.dejavu_fonts}/share/fonts/truetype
      '';

  skillBuilders = {
    nixconfig-conventions = mkSkill "nixconfig-conventions" ./pi-agent/skills/nixconfig-conventions;
    programming-conventions = mkSkill "programming-conventions" ./pi-agent/skills/programming-conventions;
    typst-snippets = typstSnippetsSkill;
    lecture-notes = mkSkill "lecture-notes" ./pi-agent/skills/lecture-notes;
    test-notes = mkSkill "test-notes" ./pi-agent/skills/test-notes;
    lab-notes = mkSkill "lab-notes" ./pi-agent/skills/lab-notes;
    assignment-report = mkSkill "assignment-report" ./pi-agent/skills/assignment-report;
    revision-sheets = mkSkill "revision-sheets" ./pi-agent/skills/revision-sheets;
    ebook-library = mkSkill "ebook-library" ./pi-agent/skills/ebook-library;
    ntfy = mkSkill "ntfy" ./pi-agent/skills/ntfy;
  };
in
{
  inherit skillBuilders;
  names = builtins.attrNames skillBuilders;
}
