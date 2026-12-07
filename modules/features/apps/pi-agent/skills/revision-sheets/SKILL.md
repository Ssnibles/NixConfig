---
name: revision-sheets
description: Compress a course or set of notes into a dense one-page revision sheet or an active-recall question bank.
---

# Course to revision sheet

A revision sheet is **maximum recall per page**. It is not shortened lecture
notes: it drops explanation and examples and keeps the triggers, meaning
definitions, formulas, contrasts, procedures and traps, in a form you can scan
and self-quiz from.

**The one-line test:** if you can cut a line without losing a fact you might be
asked for, cut it.

Styling comes from `typst-snippets`. For the full explanatory treatment use
`lecture-notes`; for worked exam answers use `test-notes`.

## 1. Pick the mode

Ask which is wanted, or do both.

- **Cram sheet**: one page per topic, or one page in total, high density.
- **Question bank**: active-recall prompts with answers hidden below, ordered by
  topic, for spaced repetition.

## 2. Build from the learning outcomes

- List the topics the assessment actually covers, from the course outline, past
  papers or the notes.
- For each topic, keep only definitions, formulas, contrasts, procedures and
  common traps. Drop the rest.
- Order topics by dependency, not by lecture order.

## 3. Cram-sheet layout

- Use the fullest layout the theme allows: `#grid` with two or three `1fr`
  columns, `#table` for contrasts and symbol tables, `#callout` only for traps.
- One line per fact. Lead with the term.
- Keep a formula section per topic, defining every symbol on first use.
- Mark the highest-yield items with a `badge` or bold so the eye lands on them.
- No prose paragraphs, and no worked example longer than one line.

```typst
#grid(
  columns: (1fr, 1fr),
  gutter: 12pt,
  [
    *Singleton*: one instance, global access \
    *Adapter*: wrap an incompatible interface \
    *Observer*: one-to-many change notification
  ],
  [
    *Push*: data travels with the notification \
    *Pull*: observer fetches via a getter \
    *Blob*: overgrown class anti-pattern
  ],
)
```

## 4. Question-bank layout

- One `#qa` per prompt, grouped under topic headings.
- Cover the answers, attempt recall, then check. That is the point.
- Mix question types: define, contrast, apply, spot the error.
- Keep each answer to one idea. If an answer has three parts, split it into
  three prompts.

## 5. Spaced repetition

- Number the topics and revisit on an expanding schedule: day 1, 3, 7, 14.
- Mark prompts you miss and re-test those first.
- Regenerate the sheet after each pass, dropping what you now know cold.

## 6. Quality bar

- [ ] Every learning outcome for the assessment is covered.
- [ ] The cram sheet fits its target page count when compiled. Check the PDF.
- [ ] Every formula has its symbols defined, and every contrast is complete.
- [ ] No filler, no repetition, no examples longer than necessary.
- [ ] Question-bank answers are hidden, one idea each.
- [ ] Compiles: `typst compile --root <repo> "<sheet>.typ"`.
