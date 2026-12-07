# Pi skills

Bundled skills that teach the pi coding agent this user's project, document and
study conventions. Each skill is a directory with a `SKILL.md` and, where useful,
a `references/` folder of material loaded only when needed.

## How loading works

Pi puts each skill's name, description and path into the system prompt on every
request. It loads `SKILL.md` only when the task matches the description. Nothing
in `references/` is loaded until the instructions ask for it.

So the cost model is:

| Layer | Cost | Rule |
|---|---|---|
| `description:` | every request | Say what the skill does and when to use it, in about 150 characters |
| `SKILL.md` | once, then kept in context | Keep under 16 KB and point to references for detail |
| `references/` | only when read | Put tables, templates, examples and full inventories here |

A shorter description is a direct saving on every turn. A shorter `SKILL.md` is
a saving on every turn after the skill loads. Neither should cost a rule that
changes the output: move the detail down a layer instead of deleting it.

Base conventions are not in this list. They are injected as a system rule by
`features.piAgent.baseConventions`, from `../rules/base-conventions.md`, so a
session cannot start without them. Keep things that must always apply in the
rules file, not in a skill.

## The suite

| Skill | Loads when | Depends on |
|---|---|---|
| [`nixconfig-conventions`](nixconfig-conventions/SKILL.md) | Any task in this repository | none |
| [`programming-conventions`](programming-conventions/SKILL.md) | Any code, configuration or refactoring work | none |
| [`typst-snippets`](typst-snippets/SKILL.md) | Writing or editing any `.typ` file | none |
| [`lecture-notes`](lecture-notes/SKILL.md) | Turning slides, recordings or readings into study notes | `typst-snippets` |
| [`test-notes`](test-notes/SKILL.md) | Working through a past test, exam or practice paper | `typst-snippets` |
| [`lab-notes`](lab-notes/SKILL.md) | Recording a lab, practical or exercise | `typst-snippets` |
| [`assignment-report`](assignment-report/SKILL.md) | Answering a brief in an assignment or report | `typst-snippets` |
| [`revision-sheets`](revision-sheets/SKILL.md) | Making a cram sheet or active-recall question bank | `typst-snippets` |
| [`ebook-library`](ebook-library/SKILL.md) | Curating a Calibre library or Kobo reader | none |
| [`ntfy`](ntfy/SKILL.md) | Sending Pi notifications or explaining the ntfy topics | none |

`typst-snippets` is the foundation for the notes skills. Its `SKILL.md` holds the
rules and the shapes used most often. The detail lives in four references:

- `document-conventions.md` for structure, metadata, content choices and the
  pre-delivery checklist;
- `components.md` for every snippet, callout variant and the trigger index;
- `math.md` for math expansions;
- `diagrams.md` for CeTZ, Zap and mmdr templates and the debugging checklist.

A notes skill names only the references it needs, so a lecture note does not
pull in the diagram manual unless it draws something.

## Shared conventions

Across every notes skill:

- **Read the source first.** Extract text with `pdftotext`, then render pages to
  images and read the ones with diagrams or code. Text extraction drops them.
- **Explain, do not re-type.** Notes are a learning instrument, not a copy of the
  source. Compress, connect and add a self-test.
- **Use the helpers**, never hand-rolled blocks. All styling comes from the
  shared theme.
- **Leave intentionally standalone notes alone.** A few existing lab and test
  notes carry their own preamble on purpose.
- **Compile before finishing**: `typst compile --root <repo> "<note>.typ"`, and
  fix warnings. In particular, `**` is Markdown and only warns in Typst.

## Adding a skill

1. Create `skills/<name>/SKILL.md` with frontmatter. `name` must match the
   directory. `description` must be one line, under 200 characters, with no
   `: ` in it, because pi parses frontmatter as YAML.
2. Put detail under `skills/<name>/references/` and link it from `SKILL.md`.
3. Add `<name> = mkSkill "<name>" ./pi-agent/skills/<name>;` to
   `skillBuilders` in `../pi-agent.nix`, and add a matching
   `features.piAgent.<name>` boolean option if it needs its own switch.
4. **Make sure git tracks the new files.** Nix flakes only see files in the git
   index, so stage the directory or the store copy silently omits it.
5. If the skill has a `references/example.typ`, make it a complete document that
   imports the shared theme, so the build guard compiles it.
6. Update the table above.

## Build guard

`check-skills.sh` runs at build time on every skill. It fails the build when:

- `name` is missing, malformed, or differs from the directory;
- `description` is missing, over the 200-character budget, or contains `: `;
- `SKILL.md` is over the 16 KB budget;
- the frontmatter has an unknown key, which is usually a typo;
- `SKILL.md` points at a `references/` file that does not exist;
- a `references/*.typ` that imports the theme fails to compile, **or compiles
  with a document warning** such as Markdown `**` emphasis. Font fallback
  warnings are ignored, because the build image only ships DejaVu.

The examples import `cetz`, `oxifmt`, `zap` and `mmdr` through the theme, so
`pi-agent.nix` vendors those Typst packages and passes `--package-path` and
`--font-path`, keeping the guard offline and reproducible.

Run it by hand against a complete skill directory:

```bash
bash check-skills.sh <skill-dir> --expect <name> \
  --compile --theme path/to/theme.typ --package-path <pkgs> --font-path <fonts>
```

## Bundling

`modules/features/apps/pi-agent.nix` installs `typst-snippets` with a dedicated
`runCommand`. It copies the theme, the snippet library, the page preamble and the
references, then runs `check-sync.sh` and `check-skills.sh`. Every other skill
goes through `mkSkill`, which copies the directory and runs the build guard.
