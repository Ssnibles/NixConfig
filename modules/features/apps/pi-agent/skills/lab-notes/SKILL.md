---
name: lab-notes
description: Turn lab sessions, practicals or handouts into Typst lab notes covering aim, method, results and analysis. Use for any lab record or write-up.
---

# Lab or practical to lab notes

A lab note is a **record of an experiment plus the reasoning behind it**. The
reader has the handout; what they need is a clean statement of the aim, the
method actually used, the results, and an explanation of why those results are
what they are.

**The one-line test:** if the note only reproduces the worksheet, or lists
numbers with no explanation, it is not finished.

Styling comes from `typst-snippets`. For the study-note mindset (explain,
connect, self-test) see `lecture-notes`; for a graded write-up see
`assignment-report`.

## 1. Read the handout and capture evidence

- Extract the lab sheet with `pdftotext lab.pdf -` (poppler may live under
  `/nix/store/*-poppler-utils-*/bin/`), then render the pages
  (`pdftoppm -png -r 150 lab.pdf lab`) for diagrams and expected output.
- Capture one figure per result: a waveform, query output, terminal run or
  running app. Crop to what matters, keep each file under about 500 KB, and use
  descriptive names.
- Note what went wrong while it is fresh. A "problems and fixes" note is often
  the most useful part of a lab record.

## 2. Structure

1. **Header**: theme preamble and `#note-title(date, title)`.
2. **Big picture** (`card`): the aim in one or two sentences, and the single
   concept the lab demonstrates.
3. **Aim**: what the lab is meant to show or build.
4. **Method and setup**: numbered `+ *Step N:*` items of what was actually done,
   covering the circuit, schema, inputs, tools and versions. Enough to reproduce
   it.
5. **Observations and results**: the raw evidence.
   - One `#figure(image(...), caption: [...])` per result, referenced as
     `@fig:...`.
   - Measured data in a content-hugging table.
   - Label units and axes, and state the expected value where there is one.
6. **Analysis**: why the result happened. Tie each observation to the theory,
   naming the lecture or concept, and show any calculation.
7. **Answers to the lab questions**: answer each one explicitly. `qa` fits well.
8. **Problems and fixes**: what went wrong and how it was resolved.
9. **Key takeaways** (`takeaway` callout) and a short self-test (`qa`).

## 3. Figures and data

```typst
#figure(
  image("figures/query-result.png", width: 80%),
  caption: [Rows returned by the join in @fig:query.],
) <fig:query>
```

- **Crop, do not shrink.** The important numbers must stay legible.
- **Reference every figure** in the text. An unmentioned figure is clutter.
- Prefer a fenced code block over a screenshot when the result is text, such as
  a SQL query, a trace or program output.
- Put measured values in a table, not only in prose.

## 4. Styling

- New notes use the shared theme: `#import "/templates/theme.typ": *` and
  `#show: theme.with(course: "...")`.
- Some existing lab notes are intentionally hand-styled, with their own
  background and title block. Leave them alone unless asked.
- A complete-notes generator may wrap standalone notes in a white appendix
  page. A theme-based note must therefore emit its own `#note-title` so it
  appears in the table of contents.

## 5. Quality bar

- [ ] Aim, method, results and analysis are all present and in order.
- [ ] Every result has a figure or table, and the text explains it.
- [ ] Any handout questions are answered explicitly.
- [ ] The explanation connects the result to the underlying theory.
- [ ] Figures are cropped, named, captioned and referenced.
- [ ] Compiles: `typst compile --root <repo> "<note>.typ"`.
- [ ] A reader could reproduce the lab and understand the result from the note.
