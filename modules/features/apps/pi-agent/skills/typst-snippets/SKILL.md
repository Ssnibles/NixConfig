---
name: typst-snippets
description: House style for any .typ file, covering the theme, callouts, tables, code, math and diagrams. Load before writing or editing Typst.
---

# Typst house style

Reproduce the user's canonical snippets. Do not invent markup, colours or
spacing when a snippet already covers the construct. `references/typst.lua` is
the source of truth; `references/theme.typ` is the shared theme it styles.

If the document is course material, also load `lecture-notes`. If it is a test
or exam paper, load `test-notes` instead. This skill covers how a document
looks, not what it should contain.

## Read only what the task needs

| Need | Read |
|---|---|
| Structure, metadata, content choices, checklist | `references/document-conventions.md` |
| The full component inventory and trigger index | `references/components.md` |
| Math expansions | `references/math.md` |
| CeTZ, Zap, mmdr templates and debugging | `references/diagrams.md` |
| A worked body in this style | `references/example.typ` |
| The exact snippet source | `references/typst.lua` |

Read `document-conventions.md` before writing or restructuring a document. Read
`diagrams.md` before drawing anything. The shapes in this file cover ordinary
notes; read `components.md` only when you need a variant or the full trigger
list.

## Start every document like this

```typst
#import "/templates/theme.typ": *
#show: theme.with(course: "COMPXxxx")

#set document(title: "Lecture X — Title")
#let date = "Week N"

#note-title(date, "Lecture X — Title")
```

`references/page-preamble.typ` is exactly this header.

- Compile with the repository as the Typst root, for example
  `typst compile --root ~/Uni "<note>.typ"`. The theme import is root-relative.
- If the notes repository already has `templates/theme.typ`, that file wins.
  Read the repository's `AGENTS.md` for its note shape.
- If it does not, copy `references/theme.typ` into `templates/theme.typ` first.
  Every helper and token depends on it.
- `page-type: "notes"` is the default: a running header on every page, for
  self-study. `page-type: "lecture"` gives a numbered footer for a handout. Pick
  one for the whole document.
- Never inline a preamble, redefine a theme token, or hardcode a font, colour,
  page size or margin.

## Helpers

These arrive with the `#import`. Call them instead of writing raw `#block(...)`.

```typst
#callout(icon, title, colour, body)         // coloured left-accent callout
#card(body)                                // neutral bordered card
#qa(question, answer)                      // stacked Q + bold-A retrieval pair
#uml-class(name, fields: (), methods: ())  // UML class box, arrays for fields
#proof(body)                               // grey proof block with QED
#bigo(title, body)                         // blue Big-O complexity card
#keep-together(body)                       // keep a block on one page when it fits
#note-title(date, title)                   // date + outlined title heading
```

`#callout` takes the bare palette hex, for example `"#3182ce"`, and derives the
border and fill. The theme wraps tables, code blocks, callouts, cards, proofs
and Big-O cards in `keep-together` already. Do not work around that with manual
page breaks.

## Palette

| Role   | Hex       | Use for                          |
|--------|-----------|----------------------------------|
| blue   | `#3182ce` | note, info, definition           |
| green  | `#38a169` | tip, theorem, solution           |
| orange | `#dd6b20` | warning, example, takeaway       |
| red    | `#e53e3e` | caution, danger, important       |
| purple | `#805ad5` | lemma, question, problem         |
| grey   | `#718096` | remark, proof                    |

Text is sans-serif through `font-sans`; headings and the title use `font-serif`;
code uses `font-mono`. Each is a fallback list. Never name a family directly.
The full icon and colour table for every callout variant is in
`references/components.md`.

## Canonical shapes

Callout:

```typst
#callout("📖", "Definition — injection:", "#3182ce")[User data is treated as code.]
```

Table. Keep the wrapper, `auto` columns and `ui-border` separators. Put header
rows in `table.header(...)`; never add `width: 100%` or `Nfr` columns.

```typst
#block(radius: ui-radius, clip: true, stroke: 0.5pt + ui-border)[
  #table(
    columns: (auto, auto),
    fill: (col, row) => if row == 0 { ui-surface-raised } else { none },
    inset: (x: 10pt, y: 6pt),
    stroke: (x, y) => (top: if y > 0 { 0.5pt + ui-border } else { none }, left: if x > 0 { 0.5pt + ui-border } else { none }),
    table.header([*Header 1*], [*Header 2*]),
    [Row 1 Cell 1], [Row 1 Cell 2],
  )
]
```

Code. Use the theme's fenced blocks and put the filename on the first line only
when it looks like one (`main.rs`, `schema.sql`).

````typst
```python
example.py
print("hello")
```
````

Line numbers are on by default. Use `#noln[...]` or `#ln[...]` for one block, or
`#code-line-numbers.update(false)` for the document. Never apply
`code-show-rule` on top of the theme; it double-borders inline code.

Math is `$...$` inline and `$ ... $` on its own line, with Typst names, never
LaTeX. Define every symbol on first use. Expansions are in `references/math.md`.

## Hard rules

- Typst is not Markdown. `*...*` is strong and `_..._` is emphasis. Never emit
  `**` or `__`: they parse as an empty strong block and only warn. Replace each
  pair in an existing file with a single delimiter.
- Delimiters need a word boundary. To bold part of a word use
  `#strong[C]lass`, never `*C*lass`, which never closes.
- Inline code is one backtick pair. Doubled backticks draw the pill twice.
- One level-1 heading only. `#note-title` emits it; sections start at `==`.
- No new packages beyond `cetz`, `zap` and `mmdr`.
- No screenshots where a code-generated diagram belongs.

## Before finishing

1. Compile with the repository as the root.
2. Read the warnings. Fix every `no text within stars` and unclosed delimiter.
3. Render each page that carries a diagram to a PNG and look at it. Overlapping
   labels and edges through boxes are not compile errors.
4. Check the document against the pre-delivery checklist in
   `references/document-conventions.md`.

## Maintenance

`references/typst.lua` is copied at build time from
`modules/features/nvim-src/snippets/typst.lua`, which is the source of truth.
Edit that file, not the copy. `references/theme.typ` is the shared theme and
`references/page-preamble.typ` is the output of the `page` snippet. The theme,
the `page` snippet and the preamble are checked for drift by `check-sync.sh` at
build time, so change them together.
