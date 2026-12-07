---
name: assignment-report
description: Turn briefs, specifications or mark schemes into Typst assignment reports that address every requirement and mark.
---

# Brief to assignment report

An assignment report is **an argument addressed to the marker**. It shows that
every requirement in the brief has been met, and explains the decisions behind
the work. Organise it around the mark scheme, not around the order the brief
happened to use.

**The one-line test:** if a requirement or mark-scheme item cannot be found in
the report, it is missing.

Styling comes from `typst-snippets`. This skill covers the content and argument
of a graded document. `lab-notes` covers a lab record; `lecture-notes` and
`test-notes` cover revision material.

## 1. Read the brief and the mark scheme first

- Extract the brief with `pdftotext` and render any rubric or table page to an
  image (`pdftoppm -png -r 150`) so nothing is missed.
- Turn the brief into an explicit checklist of deliverables and marks. This is
  the spine of the document; every item gets a home.
- Note the constraints up front: word or page limit, required file names,
  submission format, referencing style, group versus individual work, and the
  AI-use policy.

## 2. Structure

1. **Header**: course, assignment number, title and author as the course
   requires.
2. **Big picture** (`card`): the brief in one sentence and what is being
   delivered.
3. **Requirements map**: a table of Requirement, Marks and Where addressed. Fill
   it in as you go; it doubles as the marker's index.
4. **Body, organised by requirement**, not by the brief's order:
   - **Design and approach**: the model or architecture, with diagrams
     (`uml-class`, CeTZ, mmdr) and the reasoning for key choices.
   - **Implementation**: what was built, with short, referenced code listings.
   - **Testing and evidence**: results, test tables, outputs, measurements.
   - **Discussion and evaluation**: trade-offs, limitations, what you would
     change.
5. **References**: if required, in the course's style.
6. **Appendices**: full code, raw data or long derivations that would interrupt
   the argument.

## 3. Writing

- Lead with the answer or decision, then justify it. Markers skim.
- Use the mark scheme's vocabulary so the mapping is obvious.
- Use British spelling. Expand acronyms on first use. Define symbols.
- Prefer tables and diagrams over long prose when they carry the same
  information.
- Keep code listings short and purposeful. Reference the file and the point, and
  put the full listing in an appendix if needed.

## 4. Academic integrity

- Cite every external idea, quote or code fragment.
- Do not paste AI-generated text unedited. Make it yours, and follow the course's
  AI-use policy, acknowledging use where required.
- Never fabricate results, references or test output.

## 5. Referencing

Match the course's required style. If none is given, Harvard is a safe default:
author, year, title, source, and a full reference list. Keep one style
throughout. The theme supports `#cite` and `#bibliography` if a bibliography is
wanted.

## 6. Quality bar

- [ ] Every requirement and mark-scheme item is addressed and findable.
- [ ] The constraints on length, naming and format are respected.
- [ ] Claims are justified, not just asserted.
- [ ] Diagrams and code are captioned, referenced and legible.
- [ ] Sources are cited and AI use is acknowledged per policy.
- [ ] Compiles: `typst compile --root <repo> "<report>.typ"`.
- [ ] A marker can award every mark without hunting.
