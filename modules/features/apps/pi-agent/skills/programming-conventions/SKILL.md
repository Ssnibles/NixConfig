---
name: programming-conventions
description: Conventions for writing, editing, refactoring, reviewing, debugging or configuring code. Load for every programming task.
---

# Programming conventions

The base conventions are already in force as a system rule: British English,
plain words, short comments that explain why. Do not restate them.

## Before changing code

- Read the relevant files first, including tests and the build definition.
- Find the existing pattern and follow it.
- Make the smallest change that solves the problem. Do not touch unrelated code.
- Check what the build, tests and formatter expect.

## Code

- Use clear names. Keep functions and modules focused.
- Prefer simple code over clever code.
- Handle errors where they happen. Do not hide failures or leave empty catch
  blocks.
- Do not comment out code. Delete it; version control keeps the history.
- Do not add a dependency without a reason.
- Keep formatting consistent with the surrounding code.
- Do not rename public APIs or third-party identifiers to British spellings.
  Prose changes, code stays compatible.

## Verification

- Run the relevant check, test, build or formatter after the change.
- If you cannot run it, say so and explain what remains unverified.
- Check the diff for accidental changes.
- Report what changed and why, in plain British English.
