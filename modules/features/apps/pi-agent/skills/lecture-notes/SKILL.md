---
name: lecture-notes
description: Turn lecture slides, recordings or readings into Typst study notes that explain, connect and self-test. Use when converting course material into notes or a study guide.
---

# Lecture to study notes

These documents are a **learning instrument, not a copy of the slides**. The user
already has the slides and can read them faster than a re-typed version. The
notes exist to do what slides cannot: explain the reasoning, connect ideas,
compress, and let the reader test themselves.

**The one-line test:** if the notes are mostly the slides re-typed or reordered,
they are wrong.

Working from a test, exam or practice paper is a different genre. Load
`test-notes` for the per-question worked-answer format.

## Get the source

Slides and readings are usually PDFs. Extract the text *and* the figures.

- `pdftotext slides.pdf -` for the prose. If poppler is not on `PATH`, look under
  `/nix/store/*-poppler-utils-*/bin/`.
- Render the pages (`pdftoppm -png -r 150 slides.pdf slide`) and read the ones
  with diagrams, screenshots, tables or code. Text extraction drops those, and
  they usually carry the lecturer's point.
- Some existing notes are intentionally hand-styled, with their own background
  and title block. Leave them alone unless asked. New notes use the theme.

## Write the argument, not the running order

- **Organise by concept, not by slide.** Merge slides that repeat one point,
  split a dense slide into the ideas it contains. Slide order is an artefact of
  the lecture, not a good structure for learning.
- **Explain the why.** Every fact, formula or definition gets the mechanism,
  reasoning or purpose the lecturer said aloud but the slide only gestured at.
- **Generate, do not copy.** Use your own words, derive the result, work the
  example. Verbatim bullet dumps are the failure mode.
- **Be concrete.** Every abstract idea gets an example and, where useful, a
  non-example or edge case.
- **Make it testable.** Add active-recall prompts, not just statements.
- **Compress hard.** Keep only what changes understanding.

## Strip this

- Admin and logistics: assessment dates, "any questions?", textbook page
  references, course housekeeping.
- Slide furniture: title-only slides, section dividers, agendas, recaps that do
  not teach, repeated branding.
- Decorative images and stock photos.
- Duplicated or near-duplicated slides.
- Anything already assumed as a prerequisite.

## Keep and add this

- The core question the lecture answers and why it matters.
- Precise definitions plus a plain-English restatement.
- Mechanisms and causal chains (how X leads to Y), not just X and Y.
- Contrasts: X versus Y, and when to use each.
- Procedures as numbered steps (`step` or `steps`).
- Formulas with the meaning of each symbol and when to reach for them.
- Worked examples that show the reasoning, not just the answer.
- Common mistakes, misconceptions and exam traps (`warning`).
- Connections to earlier topics and the wider course.
- A small number of self-test questions with answers (`qa`).

## Method

1. Survey the source and list the concepts it covers.
2. Turn each concept into a question. These become your headings and retrieval
   prompts.
3. Explain why and how for each one (elaborative interrogation).
4. Write it yourself instead of copying (the generation effect).
5. Attach a concrete example and, where useful, one visual (concrete examples
   plus dual coding).
6. Add a `qa` self-test at the end of each section (retrieval practice).
7. Link related concepts so they can be reviewed together (interleaving).

Retrieval practice, elaboration, generation, concrete examples, dual coding and
interleaving have the strongest evidence for durable learning. This is not
busywork.

## Structure

All styling comes from `typst-snippets`. Read its `references/example.typ` for a
worked body and this skill's `references/example.typ` for a full lecture-note
shape. Do not invent markup. A typical set of notes:

1. Page preamble (`page` snippet), title block, course, date.
2. **Big picture** (`card`): one short paragraph, the mental model for the topic.
3. **Objectives as questions** ("By the end you can ..."), each answerable.
4. **One section per concept**, in a logical order:
   - `definition` callout: precise definition plus plain restatement;
   - prose: the mechanism and why;
   - `example` callout: a concrete or worked example;
   - `warning` callout: the common mistake or exam trap;
   - `qa` block: one or two active-recall questions.
5. **Key takeaways**: three to six compressed points (`takeaway` callout), not a
   recap of every slide.
6. **Open questions**: gaps to resolve and links to related topics.

Adapt to the subject. A proof-heavy topic leans on `theorem` and `proof`; a
systems topic on `circuit` and `cetz`; an algorithms topic on `bigo` plus
`code-python` or `code-sql`.

## Quality bar

- Could a student who missed the lecture learn the topic from this alone?
- Is every claim explained, or merely asserted? Definitions need an example;
  formulas need an interpretation.
- Is there one example per abstract idea, and one self-test per concept?
- Is the structure conceptual rather than slide by slide? No verbatim bullets,
  agenda or recap filler, or outside material presented as the lecture's.
- No decorative diagrams, and no screenshots where a clean `cetz` or `mermaid`
  diagram belongs.
- Does it read as a coherent explanation rather than disconnected bullets and
  walls of prose?
- Could you cut 20% without losing meaning? If so, cut it. Density of meaning
  matters, not length.
- Are the facts faithful to the source? Never invent content. Mark genuine
  uncertainty as an open question.
