# Snippet components

Canonical markup for every snippet in the house style. `SKILL.md` covers the
rules and the shapes you use most; this file is the full inventory. For when to
use each component, see `document-conventions.md`.

## Palette

Reuse these exact colours. Never invent a new accent.

| Role     | Hex       | Used by                                          |
|----------|-----------|--------------------------------------------------|
| blue     | `#3182ce` | note, info, definition, corollary, table headers   |
| green    | `#38a169` | tip, theorem, solution                            |
| orange   | `#dd6b20` | warning, example, key takeaway                    |
| red      | `#e53e3e` | caution, danger, important                        |
| purple   | `#805ad5` | lemma, question, problem                          |
| grey     | `#718096` | remark, proof                                     |

Accent surfaces use a translucent variant: `rgb("<hex>35")` for the faint
border and `rgb("<hex>15")` for the fill.

## Surfaces and shape

| Token               | Dark      | Light     | Used by                   |
|---------------------|-----------|-----------|---------------------------|
| `ui-border`         | `#2e2f38` | `#e2e2e8` | every container border    |
| `ui-surface`        | `#1f1f26` | `#f7f7fa` | card and code block fill  |
| `ui-surface-raised` | `#17171c` | `#efeff3` | code block and table head |
| `ui-radius`         | `6pt`     | `6pt`     | all block corners         |
| `ui-radius-sm`      | `3pt`     | `3pt`     | badges and inline code    |

## Fonts

Each font token is a fallback list. Never hardcode a family name.

- `font-sans` is the body font. The theme's `#set text(font: font-sans)` covers
  paragraphs, lists, tables, callout content and the footer page number.
- `font-serif` is the display font. Headings, the title block and the running
  header/footer use it through the theme's show rules.
- `font-mono` is the code font, used by the code-block header icon.
- Math stays in `New Computer Modern Math`, so italic variables and display
  equations keep their conventional look.

## Convenience helpers

These arrive with `#import "/templates/theme.typ": *`. Call them instead of
writing the raw `#block(...)` markup.

```typst
#callout(icon, title, colour, body)         // coloured left-accent callout
#card(body)                                // neutral bordered card
#qa(question, answer)                      // stacked Q + bold-A retrieval pair
#uml-class(name, fields: (), methods: ())  // UML class box
#proof(body)                               // grey proof block with QED
#bigo(title, body)                         // blue Big-O complexity card
#keep-together(body)                       // keep a block on one page when it fits
#note-title(date, title)                   // date + outlined title heading
```

`#callout`'s `colour` is the bare palette hex, for example `"#3182ce"`; the
helper derives the `35` border and `15` fill. `#uml-class` expects arrays for
`fields` and `methods`, because it spreads them into a stack.

Every block the theme defines is wrapped in `keep-together`, so tables, code
blocks, callouts, cards, proofs and Big-O cards move whole to the next page
rather than splitting. A block taller than a page still breaks normally. Wrap
other content yourself when it must not split.

## Callout boxes

The canonical shape, which `#callout` renders:

```typst
#block(
	width: 100%,
	stroke: (left: 3pt + rgb("#3182ce"), rest: 0.5pt + rgb("#3182ce35")),
	fill: rgb("#3182ce15"),
	inset: (x: 12pt, y: 10pt),
	radius: ui-radius,
	[
		#text(weight: "bold", fill: rgb("#3182ce"))[📝 Note: Title] \
		#v(2pt)
		Content...
	]
)
```

Triggers, icons and colours:

| Trigger | Colour | Icon | Title |
|---|---|---|---|
| `note` | blue `#3182ce` | 📝 | Note |
| `info` | blue | ℹ | Info |
| `tip` | green `#38a169` | 💡 | Tip |
| `warning` | orange `#dd6b20` | ⚠ | Warning |
| `caution` | red `#e53e3e` | 🚨 | Caution |
| `danger` | red | 🛑 | Danger |
| `important` | red | ❗ | Important |
| `definition` | blue | 📖 | Definition |
| `theorem` | green | 📐 | Theorem |
| `lemma` | purple `#805ad5` | 🧩 | Lemma |
| `corollary` | blue | 📎 | Corollary |
| `proposition` | blue | 💡 | Proposition |
| `example` | orange | ✏ | Example |
| `question` | purple | ❓ | Question |
| `problem` | purple | ❓ | Problem |
| `solution` | green | 💡 | Solution |
| `remark` | grey `#718096` | 💬 | Remark |
| `takeaway` | orange | 📌 | Key Takeaway |

The generic `callout` snippet takes the same pattern with a colour choice
(blue, green, orange, red, purple).

## Proof and Big-O

`proof` emits `#proof(body)`, the grey `∎ Proof:` block with a QED square:

```typst
#proof[
  Suppose $n$ is even, so $n = 2k$ ...
]
```

`big-o` emits `#bigo(title, body)`, the blue "Big-O" card:

```typst
#bigo("Binary search", grid(columns: (1fr, 1fr), [lookup $O(log n)$], [space $O(1)$]))
```

## Code blocks

- The theme installs all code styling with **one** `#show raw:` rule that
  branches on `it.block`: block code gets the card and header bar, inline code
  gets the rounded `ui-surface` box. Two separate `code-raw` rules stack and
  produce a double border on inline code. Do not split or re-insert it.
- `code-show-rule` and `raw-show-rule` are only for documents without the theme.
  Do not apply them on top of the theme.
- Fences: `cb <lang>`, `code-raw`, ` ``` `, and `code-<lang>` for `python`,
  `sql`, `verilog`, `java`, `c`, `cpp`, `rust`, `javascript`, `typescript`,
  `shell`, `bash`, `nix`, `lua`, `typst`, `asm`, `html`, `css`, `json`, `go`,
  `haskell`, `php`, `xml`, `csharp`, `tcl` and `gradle`.
- Put the filename on the first line only when the header should show it. The
  show rule treats a first line as a filename only if it looks like one
  (`main.rs`, `schema.sql`), so code such as `<?php` or `<div>` is left alone.
- `lang-meta` covers `py`, `js`, `ts`, `rust`, `c`, `cpp`, `java`, `go`, `sh`,
  `bash`, `html`, `css`, `nix`, `lua`, `sql`, `json`, `yaml`, `md`, `asm`, `hs`,
  `php`, `xml`, `verilog`, `tcl`, `gradle`, `cs`, `http`, `txt`, `toml`,
  `dockerfile`, `kotlin`, `swift` and `r`. Anything else falls back to a generic
  icon.
- Line numbers are on by default. Toggle a document with
  `#code-line-numbers.update(false)` or `(true)` (the `line-numbers` snippet), or
  one block with `#noln[```py ... ```]` or `#ln[```py ... ```]`.
- PHP highlights without `<?php`. The theme re-injects a hidden opener, so write
  the block as you want it shown.
- `code-filename` builds the standalone filename banner by hand.
- `code-inline` is a single backtick pair. Never double the backticks: Typst
  parses that as two raw elements and draws the pill twice.

## Tables

Tables are rounded cards that hug their content: the wrapper shrinks to the
table and columns are `auto`. Separators use `ui-border`, and every cell stays
distinguishable without doubling the outer border. `table`, `table-3`,
`table-4` and `table-5` expand to this shape:

```typst
#block(radius: ui-radius, clip: true, stroke: 0.5pt + ui-border)[
  #table(
    columns: (auto, auto),
    fill: (col, row) => if row == 0 { ui-surface-raised } else { none },
    inset: (x: 10pt, y: 6pt),
    stroke: (x, y) => (top: if y > 0 { 0.5pt + ui-border } else { none }, left: if x > 0 { 0.5pt + ui-border } else { none }),
    table.header([*Header 1*], [*Header 2*]),
    [Row 1 Cell 1], [Row 1 Cell 2],
    [Row 2 Cell 1], [Row 2 Cell 2],
  )
]
```

- Always put header rows inside `table.header(...)`. The header repeats if a
  table taller than a page breaks, and it stays row 0 for `fill` and `stroke`.
- Do not add `width: 100%` or `Nfr` columns. That stretches the card while the
  text stays left aligned.
- `truthtable` uses the same wrapper with `align: center + horizon`, a header
  fill of `if row < 2 { ui-surface-raised } else { none }`, `stroke: none`, and a
  full-width `table.hline(stroke: 0.5pt + ui-border)` after the input row. Use
  `table.hline` rather than a per-cell stroke rule, because the row-spanned
  `OUTPUT` cell shifts the `y` indices. `truthtable-3` is the three-input
  variant. Truth tables are short, so they need no `table.header(...)`.
- Keep the wrapper, neutral header fill and `ui-border` separator exactly as
  templated. Do not reintroduce `stroke-colour` or an accent-tinted header.

## Figures and diagrams

- `figure` gives `#figure(image("path", width: 80%), caption: [...])`.
- `figure-labelled` adds `<fig:label>` for `@fig:label` references.
- `image` gives `#image("path", width: 100%)`.
- `image-grid` puts two captioned figures in a `1fr 1fr` grid.
- `mermaid`, `mermaid-erd` and `mermaid-gantt` wrap `#mermaid(...)`. Always pass
  `theme: mmdr-theme`. Use mmdr only for acyclic flows; cycles, parallel labelled
  edges and class diagrams overlap. Build those in CeTZ.
- `circuit` gives a Zap IEEE logic circuit. Always pass the theme's `zap-theme`;
  Zap's defaults are black on white and illegible on the dark page.
- `cetz` gives `#cetz.canvas({ import cetz.draw: *; ... })`.
- Figure captions are styled globally by the theme. Do not re-style them per
  figure.

Before drawing anything, read `references/diagrams.md`. Import the package at
the top of the file, compile after each diagram, then render the page to a PNG
and look at it. Overlapping labels and tangled edges are not compile errors, so
an unseen diagram is the most common way these notes look bad.

## Headings and layout

- `h1` to `h5` give `= ` to `===== ` and feed the theme's show rules.
- `columns`, `columns-3`, `column-break` and `page-break` cover layout.
- `align` gives `#align(center|left|right)[...]`.
- `grid` gives a two-column `#grid` with `gutter: 10pt`.

## Text formatting

`bold` `*bold*`, `italic` `_italic_`, `strikethrough` `#strike[...]`,
`highlight` `#highlight[...]`, `smallcaps` `#smallcaps[...]`,
`superscript` `#super[...]`, `subscript` `#sub[...]`.

Typst emphasis is not Markdown. `*...*` is strong and `_..._` is emphasis.
There is no `**` or `__`. Typst has no Markdown mode, so `**bold**` parses the
doubled stars as an empty strong block and emits a `no text within stars`
warning. Never emit `**` or `__` in a `.typ` file; replace each pair in an
existing file with a single delimiter.

Delimiters must sit on a word boundary. A `*` followed directly by a letter does
not close the run, so `*C*lass` fails to compile. To bold part of a word, use
the function form: `#strong[C]lass`, `#strong[R]esponsibilities`.

## Note-taking elements

- `step` and `steps` give numbered `+ *Step N:*` items.
- `key-value` and `term` give a bold term plus definition.
- `badge` gives an inline pill:
  `#box(fill: rgb("<hex>20"), inset: (x: 6pt, y: 2pt), radius: ui-radius-sm)[...]`.
- `qa` gives `#qa[question][answer]`.
- `uml-class` gives `#uml-class("Name", fields: ("- field: Type",), methods: ("+ method(): Type",))`.
- `card` gives `#card[body]`.
- `box` gives `#box(stroke: 0.5pt + ui-border, inset: (x: 12pt, y: 10pt), radius: ui-radius, width: 100%)[...]`.
- `todo` and `done` give `- [ ]` and `- [x]`.
- `quote` gives `#quote(attribution: [...])[...]`.
- `divider` gives `#line(length: 100%, stroke: 0.6pt + stroke-colour)`.
- `footnote` gives `#footnote[...]`.
- `table-of-contents` gives `#outline(title: [Contents], depth: 2)`. Entries are
  clickable.
- `title` gives `#note-title(date, title)`.
- `date` gives the current date as `dd Month YYYY`.

## Links

`link` gives `#link("url")[text]`, `url` gives `#link("url")`, and
`link-underline` gives `#show link: underline`.

## Trigger quick index

Boilerplate: `page`

Callouts: `note` `info` `tip` `warning` `caution` `danger` `important`
`definition` `theorem` `lemma` `corollary` `proposition` `example` `question`
`problem` `solution` `remark` `takeaway` `proof` `callout` `big-o`

Code: `code-show-rule` `raw-show-rule` `code-filename` `code-inline`
`line-numbers` `no-line-numbers` `with-line-numbers` `code-block` `code-fence`
`code-raw` and `code-python` `code-sql` `code-verilog` `code-java` `code-c`
`code-cpp` `code-rust` `code-javascript` `code-typescript` `code-shell`
`code-bash` `code-nix` `code-lua` `code-typst` `code-asm` `code-html` `code-css`
`code-json` `code-go` `code-haskell` `code-php` `code-xml` `code-csharp`
`code-tcl` `code-gradle`

Notes and lists: `step` `steps` `key-value` `term` `badge` `qa` `uml-class`
`card` `box` `todo` `done` `quote` `date` `divider` `footnote`
`table-of-contents` `title`

Tables: `table` `table-3` `table-4` `table-5` `truthtable` `truthtable-3`

Figures and diagrams: `figure` `figure-labelled` `figure-content` `image`
`image-grid` `circuit` `cetz` `mermaid-erd` `mermaid-gantt` `mermaid`
`cetz-setup` `mermaid-setup` `big-o`

Layout: `h1` `h2` `h3` `h4` `h5` `columns` `columns-3` `column-break`
`page-break` `align` `grid`

Links: `link` `url` `link-underline` `label` `ref` `cite` `bib`

Formatting: `bold` `italic` `strikethrough` `highlight` `smallcaps`
`superscript` `subscript`

Math: see `math.md` for the full trigger list and expansions.
