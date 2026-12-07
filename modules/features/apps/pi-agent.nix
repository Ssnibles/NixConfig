# Pi coding agent.
{ inputs, ... }:
{
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.piAgent;

      effectivePackage =
        if cfg.useBun then
          inputs.pi-agent.packages.${pkgs.stdenv.hostPlatform.system}.coding-agent-bun
        else
          cfg.package;

      extDir = "${effectivePackage}/lib/node_modules/@earendil-works/pi-coding-agent/examples/extensions";

      enabledBuiltinExtensions =
        lib.optional cfg.planMode "${extDir}/plan-mode/index.ts"
        ++ lib.optional (cfg.interactiveChoice || cfg.questionnaire) "${extDir}/questionnaire.ts"
        ++ lib.optional cfg.question "${extDir}/question.ts"
        ++ lib.optional cfg.gitCheckpoint "${extDir}/git-checkpoint.ts"
        ++ lib.optional cfg.protectedPaths "${extDir}/protected-paths.ts"
        ++ lib.optional cfg.permissionGate "${extDir}/permission-gate.ts"
        ++ lib.optional cfg.subagent "${extDir}/subagent/index.ts"
        ++ lib.optional cfg.todo "${extDir}/todo.ts"
        ++ lib.optional cfg.handoff "${extDir}/handoff.ts"
        ++ lib.optional cfg.summarize "${extDir}/summarize.ts"
        ++ lib.optional cfg.sessionName "${extDir}/session-name.ts";

      headerExtension = lib.optional cfg.header ./pi-agent/custom-header.ts;
      footerExtension = lib.optional cfg.footer ./pi-agent/custom-footer.ts;

      allExtensions = enabledBuiltinExtensions ++ headerExtension ++ footerExtension ++ cfg.extensions;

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

      bundledSkills = map (name: skillBuilders.${name}) cfg.bundledSkills;

      # Base conventions used to be a skill, which meant a session could start
      # without ever loading them. Rules are injected into the system prompt, so
      # they always apply. The two are concatenated rather than merged so a
      # caller adding rules does not silently drop the base ones.
      baseRules = ./pi-agent/rules/base-conventions.md;

      effectiveRules =
        if !cfg.baseConventions then
          cfg.rules
        else if cfg.rules == null then
          baseRules
        else
          # toFile adds the concatenated rules to the store during evaluation.
          # A derivation would be rejected: the option takes text or a path.
          builtins.toFile "pi-rules.md"
            "${builtins.readFile baseRules}\n\n${
              if builtins.isPath cfg.rules then builtins.readFile cfg.rules else cfg.rules
            }";

      defaultSettings = {
        inherit (cfg) defaultProvider defaultModel;
        # Compaction keeps the last 20k tokens by default. Retaining 16k trims
        # the steady-state prompt after each compaction without cutting the
        # recent turn the work depends on.
        compaction.keepRecentTokens = 16000;
      }
      // lib.optionalAttrs cfg.header {
        # The custom header already reports the session, so pi's loaded-resource
        # listing is noise. "header" keeps the header itself, which the custom
        # one replaces.
        quietStartup = "header";
      };
    in
    {
      imports = [
        inputs.pi-agent.nixosModules.default
      ];

      options.features.piAgent = {
        enable = lib.mkEnableOption "the Pi terminal coding agent";

        package = lib.mkOption {
          type = lib.types.package;
          default = inputs.pi-agent.packages.${pkgs.stdenv.hostPlatform.system}.coding-agent;
          defaultText = lib.literalExpression "inputs.pi-agent.packages.\${pkgs.stdenv.hostPlatform.system}.coding-agent";
          description = "The pi package to install.";
        };

        useBun = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Whether to use the Bun-built pi package variant instead of npm.";
        };

        jail = {
          enable = lib.mkEnableOption "Bubblewrap isolation for pi using jail.nix";
        };

        # Built-in extension toggles.
        interactiveChoice = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable interactive choice/question prompts (questionnaire tool for single and multi-question select prompts with custom input).";
        };

        questionnaire = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Load the questionnaire tool even when interactiveChoice is off.";
        };

        question = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable lightweight single-question choice prompt extension (question.ts).";
        };

        planMode = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable plan-mode extension (adds /plan command and --plan flag for read-only exploration).";
        };

        gitCheckpoint = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable git-checkpoint extension (creates automatic git stash checkpoints per turn for rollback).";
        };

        protectedPaths = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable protected-paths extension (blocks writes to sensitive paths like .env, .git/, node_modules/).";
        };

        permissionGate = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable permission-gate extension (prompts for confirmation before destructive shell commands).";
        };

        subagent = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable subagent extension (delegate tasks to specialised subagents with isolated context).";
        };

        todo = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable the todo tool for multi-step work. Adds one tool declaration to every request.";
        };

        handoff = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable the /handoff command, which carries context into a fresh session instead of a lossy compaction. No per-turn prompt cost.";
        };

        summarize = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable the /summarize command for a readable recap of the session. No per-turn prompt cost.";
        };

        sessionName = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable the /session-name command so long sessions stay findable. No per-turn prompt cost.";
        };

        extensions = lib.mkOption {
          type = lib.types.listOf (lib.types.either lib.types.path lib.types.str);
          default = [ ];
          description = "List of custom extension paths or TypeScript files passed to pi via --extension.";
        };

        header = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Replace the default startup header with a custom pi mascot header (ASCII art + session info).";
        };

        footer = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Replace the default footer with a status line: location, git branch, model, tokens, cost and context usage.";
        };

        defaultProvider = lib.mkOption {
          type = lib.types.str;
          default = "deepseek";
          description = "Default model provider written to pi settings.json.";
        };

        defaultModel = lib.mkOption {
          type = lib.types.str;
          default = "deepseek-flash";
          description = "Default model written to pi settings.json.";
        };

        settings = lib.mkOption {
          type = lib.types.attrs;
          default = { };
          example = lib.literalExpression ''
            {
              defaultProvider = "anthropic";
              defaultModel = "claude-3-7-sonnet";
            }
          '';
          description = "Settings merged into ~/.pi/agent/settings.json at launch.";
        };

        rules = lib.mkOption {
          type = lib.types.nullOr (
            lib.types.either lib.types.lines (lib.types.addCheck lib.types.path builtins.isPath)
          );
          default = null;
          description = ''
            Extra system prompt instructions, or a path to a markdown file.
            Appended after the base conventions, which are added automatically.
          '';
        };

        skills = lib.mkOption {
          type = lib.types.listOf lib.types.path;
          default = [ ];
          description = "List of skill directories passed to pi via --skill.";
        };

        baseConventions = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Inject the base conventions as a system rule. They set British
            English and short, plain comments for every task. As a rule they
            cannot be skipped, which a skill could be.
          '';
        };

        bundledSkills = lib.mkOption {
          type = lib.types.listOf (lib.types.enum (builtins.attrNames skillBuilders));
          default = builtins.attrNames skillBuilders;
          description = "Skills bundled from the repository and passed to pi via --skill.";
        };
      };

      config = lib.mkIf cfg.enable {
        programs.pi.coding-agent = {
          enable = true;
          package = lib.mkDefault effectivePackage;
          jail.enable = cfg.jail.enable;
          settings = lib.mkDefault (lib.recursiveUpdate defaultSettings cfg.settings);
          rules = lib.mkIf (effectiveRules != null) (lib.mkDefault effectiveRules);
          skills = lib.mkIf (cfg.skills != [ ] || bundledSkills != [ ]) (
            lib.mkDefault (bundledSkills ++ cfg.skills)
          );
          extensions = lib.mkIf (allExtensions != [ ]) (lib.mkDefault allExtensions);
        };

        # Faster builds from binary caches.
        nix.settings = {
          substituters = [ "https://pi.cachix.org" ];
          trusted-public-keys = [
            "pi.cachix.org-1:lGeoGJaZ5ZDabuRzkcD5EBTNnDM4HJ1vqeOxlWk1Flk="
          ];
        };
      };
    };
}
