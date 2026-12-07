# Document conventions

The choices around the snippets: structure, metadata, content, language and the
pre-delivery checklist. `SKILL.md` holds the rules and the shapes used most
often; `components.md` holds the full component inventory. For a short worked
body that follows these rules, see `example.typ`.

## 1. Start from the shared theme

A document starts with the theme import and `#note-title`, exactly as in
`page-preamble.typ`:

```typst
#import "/templates/theme.typ": *
#show: theme.with(course: "COMPXxxx")

#set document(title: "Lecture X — Title")
#let date = "Week N"

#note-title(date, "Lecture X — Title")
```

- The theme (`references/theme.typ`; `templates/theme.typ` in a notes repo)
  defines `theme`, `note-title`, the colours, the `ui-*` tokens, the font
  tokens, `mmdr-theme`, `zap-theme` and the show rules. Everything else assumes
  it exists.
- A project-local `templates/theme.typ` wins. Never redefine those variables or
  hardcode their values.
- Compile with the repository as the Typst root, for example
  `typst compile --root ~/Uni "<note>.typ"`.

## 2. Document metadata

- Give the document a title with `#set document(title: "...")` or exactly one
  `= ` level-1 heading.
- Pass `course` to `theme.with(...)`. Set `date` as a local before
  `#note-title`.
- Use `#note-title(date, title)` instead of hand-writing the block. It renders
  the date centred and the title centred beneath it, with hyphenation off, as a
  real level-1 heading that feeds the outline and PDF bookmarks.
- `page-type: "notes"` is self-study notes, with a running header. `page-type:
  "lecture"` is a handout, with a numbered footer. Pick one and keep it.

## 3. Structure

- **The title is the one level-1 heading.** `#note-title` emits it. Do not add a
  separate `= ` heading that repeats it. Section headings start at `==`.
- `==` for each major concept, `===` for sub-points, without skipping levels.
- Order sections by concept dependency, not by slide order.
- One idea per section. If a heading needs "and", it is probably two sections.
- Use `#pagebreak()` only between major topics.
- Let the theme keep blocks together. Tables, code blocks, callouts, cards,
  proofs and Big-O cards move whole to the next page. Do not fight it with
  manual page breaks or `breakable: false`. Wrap other content in
  `#keep-together[...]` when it must not split.
- Put related things side by side with `#grid(columns: (1fr, 1fr), align:
  center + horizon, ...)`, such as a diagram and its explanation.

## 4. Content to component

The theme helpers are listed in `SKILL.md`; `components.md` has every variant and
the full trigger index. This is the mapping from what you want to say:

| Content | Use |
|---|---|
| Definition | `definition` callout |
| Theorem, lemma, corollary, proposition | the matching callout |
| Proof | `#proof[...]` |
| Worked example | `example` callout |
| Mistake, trap, caution | `warning` or `caution` |
| Shortcut | `tip` |
| Aside | `note` or `info` |
| Emphasis, danger | `important` or `danger` |
| Summary point | `takeaway` |
| Exercise, question, solution | `question`, `problem`, `solution` |
| Tangential remark | `remark` |
| Retrieval pair | `#qa[Q][A]` |
| Numbered procedure | `step` or `steps` |
| Term and definition line | `key-value` or `term` |
| Comparison or truth table | `table`, `table-3`, `truthtable` |
| Algorithm cost | `big-o` |
| Code | a fenced `code-*` block, or inline `code-inline` |
| Diagram | see `diagrams.md` |
| Tag or label | `badge` |
| Footnote | `footnote` |
| Table of contents | `table-of-contents` |
| Cross-referenced figure | `figure-labelled`, then `@fig:label` |

## 5. Math

- Inline math with `$...$` inside a sentence; display math with `$ ... $` on its
  own line.
- Use Typst math names, never LaTeX: `<=`, `>=`, `!=`, `arrow`, `real`,
  `infinity`, `in`, `subset`, `union`, `intersection`, `therefore`, `because`,
  `forall`, `exists`, and Greek names.
- Multi-line derivations use `equation` or `equation-align`, aligned on `&=`.
- Define each symbol on first use, and keep display equations out of a
  paragraph.
- The expansions are in `math.md`.

## 6. Code

- Fence code with the language tag and use the theme's block styling.
- Put the filename on the first line only when a header is wanted. The show rule
  treats a first line as a filename only if it looks like one (`main.rs`,
  `schema.sql`), so code such as `<?php` or `<div>` is left alone.
- Line numbers are on by default. Toggle a document with
  `#code-line-numbers.update(false)` or one block with `#noln[...]` or
  `#ln[...]`.
- Inline identifiers use one backtick pair. Doubled backticks draw the pill
  twice.
- Do not apply `code-show-rule` or `raw-show-rule` on top of the theme. Those
  are only for documents without the theme.
- PHP highlights without `<?php`. Write the block as you want it shown.

## 7. Diagrams

`diagrams.md` has the tools, imports and templates. The rules:

- **All diagrams are code-generated.** Never paste a screenshot or photo unless
  the figure is inherently an image, such as software UI, a photograph or a
  scan.
- **CeTZ when the layout needs routing**: state machines and automata with
  cycles, class or collaboration diagrams, block and data-flow diagrams,
  coordinate sketches.
- **`mmdr` only for what it lays out cleanly**: sequence, Gantt, pie, git, ER,
  and simple acyclic flows with at most one edge per pair of nodes. Cycles and
  parallel labelled edges produce stacked arrowheads and overlapping labels.
- **Logic circuits use Zap.**
- Add the import at the top of the file. `mmdr` diagrams must pass
  `theme: mmdr-theme`.
- Wrap each diagram in `#figure(caption: [...])[...]`, centre it, and refer to it
  in the text.
- **Render the figure and look at it before moving on.** Overlapping labels and
  tangled edges are not compile errors, so an unseen diagram is the most common
  way these notes look bad.
- Captions are styled globally by the theme. Do not wrap them in your own
  `#text(...)`.

## 8. Text and emphasis

- `*bold*` marks a key term on first use, `_italic_` gives emphasis.
- Typst is not Markdown. There is no `**` or `__`; a doubled star is an empty
  strong block that only warns. Never write them.
- Delimiters need a word boundary. To bold letters inside a word use
  `#strong[C]lass`, not `*C*lass`, which never closes.
- One backtick pair for identifiers, file paths and commands.
- `-` for unordered lists, `+` for ordered steps, `key-value` for term lists.
- Do not indent or add blank lines to fake spacing. The show rules and `par`
  settings handle it.

## 9. Language and tone

- Use British spelling: `-ise` and `-isation`, colour, centre, analyse,
  behaviour, licence as a noun.
- Write concisely. Cut filler such as "basically" and "it is important to note
  that".
- Use one term for a concept throughout, matching the lecturer.
- Prefer the active voice and plain words.

## 10. Colour and type

- Never hardcode page, font or colour settings. Use `theme`, `text-colour`,
  `ui-*`, `font-sans`, `font-serif`, `font-mono` and `mmdr-theme`.
- Body text is sans-serif through `font-sans`. Headings, the title block and the
  running header are serif through `font-serif`. Do not set a font yourself.
- Math stays in `New Computer Modern Math`, so italic variables keep their
  conventional look.
- Accents come from the fixed palette in `SKILL.md`. Do not invent new ones.

## 11. Prohibited

- Third-party packages beyond `cetz`, `zap` and `mmdr`.
- Overriding the font, page size, margins or colours set by the theme.
- Reordering or rewriting the theme or the note header.
- LaTeX syntax (`\frac`, `\begin{...}`) or Markdown syntax (`###`, `**bold**`,
  pipe tables) in `.typ` files.
- Screenshots where a code-generated diagram belongs.
- Inventing content that was not in the source.

## 12. Continuity

- Open each topic by linking it to the previous one.
- Reuse the same notation across documents in a course.
- End each major section with takeaways and a self-test.

## Pre-delivery checklist

- [ ] Theme imported and applied; title via `#note-title`.
- [ ] One level-1 heading, and heading levels not skipped.
- [ ] Every code block has a language tag, with no stray show rules.
- [ ] Tables use the snippet shape, `auto` columns, and `table.header(...)`.
- [ ] Every diagram is imported, themed, captioned and code-generated.
- [ ] Diagrams have been rendered and looked at.
- [ ] Math uses Typst names, and symbols are defined.
- [ ] No hardcoded colours or fonts, and no new packages.
- [ ] British spelling and consistent terminology.
- [ ] No LaTeX or Markdown syntax, and no `**`.
- [ ] The document compiles without warnings.
