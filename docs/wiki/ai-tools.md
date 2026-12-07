# AI Development Tools: Pi Coding Agent

This guide details the AI development tooling configured in NixConfig, including the Pi terminal coding agent harness and developer CLI assistants.

---

## Overview

The configuration integrates autonomous and interactive AI coding tools designed for fast, local-first, and battery-conscious workflows across workstation and laptop environments:

| Tool | Primary Purpose | Host Execution & Backend | Nix Module Location |
| :--- | :--- | :--- | :--- |
| **Pi Coding Agent** | Terminal AI pair programmer & tool harness | Local CLI (`pi.nix`), Bubblewrap sandboxing option | `modules/features/apps/pi-agent.nix` |
| **Antigravity CLI** | AI assistant CLI | Local binary (`antigravity-cli`) | `modules/features/apps/development.nix` |
| **OpenCode** | Terminal AI assistant | Local binary (`opencode`) | `modules/features/apps/development.nix` |

---

## Pi Coding Agent

Pi is an extensible terminal coding agent harness packaged via `github:lukasl-dev/pi.nix`. It provides interactive code generation, file system manipulation, command execution, and prompt extensions.

### Configuration Options

The module `modules/features/apps/pi-agent.nix` provides declarative options exposed under `features.piAgent`:

```nix
features.piAgent = {
  enable = true;
  useBun = false;           # Set true to use Bun-built package variant
  jail.enable = false;      # Optional Bubblewrap sandbox isolation

  # Built-in extension toggles
  interactiveChoice = true; # Questionnaire tool for single/multi-choice select prompts
  question = false;         # Lightweight single-question choice prompt
  planMode = false;         # Adds /plan command & --plan flag for read-only exploration
  gitCheckpoint = true;     # Automatic Git stash checkpoints per turn for rollback
  protectedPaths = true;    # Blocks writes to sensitive paths (.env, .git/, node_modules/)
  permissionGate = false;   # Prompts for confirmation before destructive shell commands
  subagent = false;         # Delegates tasks to specialised subagents with isolated context

  # Custom extensions, skills, and rules
  extensions = [ ];         # Paths or TypeScript files passed via --extension
  skills = [ ];             # Directory paths passed via --skill
  rules = null;             # System prompt instructions or path to rules markdown
  settings = { };           # Merged into ~/.pi/agent/settings.json
};
```

### Host Configurations

Both `desktop` and `laptop` hosts have Pi enabled with safety extensions active:
- `interactiveChoice = true`: Enables questionnaire prompts for interactive selections.
- `gitCheckpoint = true`: Creates turn-by-turn stash checkpoints allowing seamless undo of unintended code changes.
- `protectedPaths = true`: Prevents modifications to `.env` files, `.git` metadata, and dependencies.

### ntfy notifications

`hosts/baseline.nix` adds the local extension
`modules/features/apps/pi-agent/extensions/ntfy.ts`. It reads `NTFY_PI_URL`,
`NTFY_PI_TOPIC` and `NTFY_PI_TOKEN` from the shell and publishes to the `pi`
topic on the self-hosted ntfy server.

Events:

- `agent_settled`: run finished, or aborted
- `ui_prompt_start`: a questionnaire, confirm, select, editor or permission
  prompt is waiting
- `ui_prompt_end`: the prompt was answered

Tool failures are not reported: a failed command or edit is normal working
state. The `ntfy` skill tells the agent when to send a manual message instead,
for a real blockage, missing information, a long-running step, or a finding the
user should see.

The token is stored in sops as `NTFY_PI_TOKEN`. Run `/reload` in Pi after
changing the extension, or start a new session. See [Self-hosted
ntfy](ntfy.md).

### Sandboxing with Bubblewrap (jail.nix)

When `features.piAgent.jail.enable = true` is configured, Pi runs inside an unprivileged Bubblewrap sandbox (`jail.nix`), restricting filesystem writes strictly to the active workspace directory while allowing network access for API model calls.

### Binary Cache

The Pi module automatically registers the Cachix binary cache to eliminate long compilation times:
- Cache URL: `https://pi.cachix.org`
- Public Key: `pi.cachix.org-1:lGeoGJaZ5ZDabuRzkcD5EBTNnDM4HJ1vqeOxlWk1Flk=`

### Pi Agent Skills Suite & Build-Time Verification

NixConfig packages a dedicated suite of project, documentation, academic and Typst skills in `modules/features/apps/pi-agent/skills/`, passed into Pi via `features.piAgent.skills`:

| Skill | Purpose | Key Snippets & Conventions |
| :--- | :--- | :--- |
| **`nixconfig-conventions`** | Project layout, module patterns, naming and design | Feature modules, helpers, research and verification |
| **`programming-conventions`** | General code, configuration and refactoring work | Small changes, existing patterns, verification |
| **`assignment-report`** | University assignment reports | Assignment headers, problem-solution blocks, appendices |
| **`lab-notes`** | Laboratory experiment documentation | Equipment tables, step-by-step procedures, data logs |
| **`lecture-notes`** | Academic course lecture notes | `#definition`, `#theorem`, `#example`, `#warning`, `#takeaway` |
| **`revision-sheets`** | Compact exam revision sheets | Multi-column cheat sheets, formula summaries |
| **`test-notes`** | Software testing records | Test matrices, test-case definitions, edge-case tables |
| **`typst-snippets`** | Typst snippet library & conventions | Mathematical sets (`RR`, `NN`, `ZZ`, `QQ`, `CC`), `#uml-class`, diagrams |
| **`ebook-library`** | Calibre and Kobo library curation | Tag vocabulary, bookshop-style shelves, `metadata.db` and `KoboReader.sqlite` SQL traps |
| **`ntfy`** | Pi notifications and the self-hosted ntfy topics | Lifecycle events, manual messages and priorities |

Every skill contains an upstream-compatible `SKILL.md` adhering to the Agent Skills standard (YAML frontmatter with `name` and `description`).

#### Automated Verification Tooling
To prevent documentation drift and broken examples, NixOS tests all skills during derivation builds and CI:
- **`check-skills.sh`**: Validates `SKILL.md` frontmatter, verifies tool dependencies, and optionally compiles Typst code samples against `modules/packages/uni-notes/theme.typ`.
- **`check-sync.sh`**: Verifies that Typst preambles, fonts, page setups, and `#uml-class` conventions in `typst-snippets` remain 100% in sync with the `uni-notes` Typst theme.

### Usage

```bash
# Start an interactive pair programming session in current directory
pi

# Run with plan mode for read-only codebase exploration
pi --plan

# Run with a specific prompt
pi "refactor error handling in src/main.rs"
```

---


## Antigravity CLI & OpenCode

Included in `modules/features/apps/development.nix`:

- **Antigravity CLI** (`pkgs.antigravity-cli`): Advanced coding assistant CLI supporting code editing, subagents, and automated pair programming workflows.
- **OpenCode** (`pkgs.opencode`): Lightweight terminal AI assistant for code analysis and refactoring.
