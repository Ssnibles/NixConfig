# Pi agent

`pi-agent.nix` owns this setup. At launch the wrapper passes the base
conventions as a system prompt, every bundled skill with `--skill`, and the
selected extensions with `--extension`.

## Token budget

The context is billed on every request, so the always-on layers are kept small.

| Layer | When it is paid | Budget |
|---|---|---|
| `rules/base-conventions.md` | every request | about 1.4 KB |
| Skill descriptions | every request | about 1.5 KB for all ten |
| A skill's `SKILL.md` | once loaded, then kept | 16 KB |
| `references/` | only when read | no budget, keep it focused |

The rules file carries British spelling, writing and comment rules. The long
spelling table was replaced by one line of examples: same coverage, about 850
bytes less on every request. Skill descriptions were cut from about 3.1 KB to
1.3 KB by keeping only what the skill does and when to load it.

Detail is not deleted, it is moved down a layer. `typst-snippets/SKILL.md` went
from 26 KB to 6.5 KB by moving the full component inventory to
`references/components.md`, which is read only when a construct is needed. The
build guard fails the build if either budget is exceeded, so the prompt cannot
creep back without a deliberate change.

Compaction keeps 16k recent tokens instead of the default 20k. That trims the
steady-state prompt after each compaction without dropping the turn the work
depends on.

## Extensions

Enabled by default through `hosts/baseline.nix`:

| Extension | Per-turn cost | Why |
|---|---|---|
| `questionnaire.ts` | one tool | Structured choice and confirm prompts |
| `git-checkpoint.ts` | none | A stash per turn, so a bad edit can be rolled back |
| `protected-paths.ts` | none | Blocks writes to `.env`, `.git/` and `node_modules/` |
| `custom-header.ts` | none | Startup header |
| `custom-footer.ts` | none | Status line with branch, model, tokens, cost and context usage |
| `ntfy.ts` | none | Posts finished, aborted and waiting-for-input events |
| `handoff.ts` | none | `/handoff` moves the useful context into a fresh session instead of compacting |
| `summarize.ts` | none | `/summarize` gives a readable recap without keeping the transcript |
| `session-name.ts` | none | `/session-name` makes a long-running session easy to find later |

`handoff`, `summarize` and `session-name` register commands only. They add no
tool and no prompt text, so they are safe defaults for long sessions.

Available but off, because each adds text to every request or changes behaviour:

| Extension | Cost | When it is worth it |
|---|---|---|
| `plan-mode` | prompt text and a mode | Read-only exploration before a risky change |
| `todo.ts` | one tool declaration | Long, multi-step work where the plan keeps getting lost |
| `subagent` | one tool, and each subagent repeats the system prompt | Wide exploration that would flood the main context |
| `permission-gate.ts` | none, but interrupts | Untrusted repositories |

Not recommended here:

- `custom-compaction.ts` replaces a well-tuned default and needs a second model.
- `auto-commit-on-exit.ts` commits without review.
- `codemode` only pays off with many tools. This setup has four.
- The UI-only extensions (`minimal-mode`, `hidden-thinking-label`,
  `titlebar-spinner`) cost no tokens. Add them for taste, not for context.

Turn an option on per host, for example:

```nix
features.piAgent.todo = true;
```

## Tools and settings

`defaultTools` is left at the pi default: `read`, `bash`, `edit`, `write`. Adding
`grep`, `find` or `ls` would duplicate what `bash` already does and add tool
declarations to every request.

`defaultThinkingLevel` is left at the pi default. The configured model maps
`high` to its own high setting, so thinking quality is set by the model choice
rather than by prompt text.

User settings merge over the module defaults with `lib.recursiveUpdate`, so a
host that sets one compaction value does not silently drop the others.
