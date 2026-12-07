---
name: ntfy
description: Send or explain Pi notifications for real outcomes, blockers or a heads-up worth knowing. Use when the user may be away from the session.
---

# ntfy notifications

The homeserver runs ntfy at `https://ntfy.ssnibles.xyz`.

## Topics

| Topic | Use |
| :--- | :--- |
| `pi` | Pi agent events and manual Pi messages |
| `done` | Desktop `done` helper only |
| `homeserver` | CPU temperature and unit failures only |

Do not publish to `done` or `homeserver` from Pi.

## Automatic events

The extension `modules/features/apps/pi-agent/extensions/ntfy.ts` already posts to
`pi` on:

- `agent_settled`: the run finished, or was aborted
- `ui_prompt_start`: a questionnaire, confirm, select, editor or permission
  prompt is waiting for the user
- `ui_prompt_end`: the prompt was answered

Do not duplicate those lifecycle messages.

Tool failures are deliberately not reported. A failed command, a rejected edit
or a failing test is normal working state and is usually retried at once.

The settle event cannot tell a good outcome from a bad one. It reports that the
run ended, not that the task succeeded. If the run ended with the work
unfinished, send the failure message yourself.

## When to send a manual message

Send one message when the session changes state in a way the user would act on.

- **Blocked.** You cannot continue: missing access, a credential, an unavailable
  service, or a requirement that is genuinely ambiguous.
- **Need information.** You need a decision or a detail only the user can
  provide, and no prompt is already waiting for them.
- **Slow.** A build, test suite, download or search is taking far longer than
  expected and the user may be waiting.
- **Heads-up.** You found something the user should know before the work
  continues: a security issue, a data-loss risk, a surprising result, or a
  change with side effects.
- **Failed.** The task cannot be finished, or only part of it can. Say what
  failed and what remains.
- **Finished something long or risky.** A high-risk change is complete, or a
  long task finished and the user asked to be told.

Examples:

```text
Stuck on the Flatpak build. Tried A and B; both fail at the same step. I need
the upstream token to continue.
```

```text
This is taking longer than expected: the test suite has run for 12 minutes.
Still working.
```

```text
You should know: the migration deletes the old cache, and it is not in the
backup set. Tell me if that is acceptable.
```

Do not send:

- routine tool failures, retries, lint or type errors you are about to fix
- progress notes for work that is on schedule
- a repeat of something the automatic events already sent

## Manual publish

The shell exports `NTFY_PI_URL`, `NTFY_PI_TOPIC` and `NTFY_PI_TOKEN` from sops.
Send a message with:

```bash
curl -fsS \
  -H "Authorization: Bearer $NTFY_PI_TOKEN" \
  -H "Title: Pi" \
  -H "Priority: default" \
  -H "Tags: robot" \
  --data "message" \
  "$NTFY_PI_URL/$NTFY_PI_TOPIC"
```

With the ntfy CLI:

```bash
NTFY_URL="$NTFY_PI_URL" ntfy publish \
  --token "$NTFY_PI_TOKEN" "$NTFY_PI_TOPIC" "message"
```

Keep the body short: what happened, the working directory, and the next action.
Do not include tokens, secrets, or large logs.

Priorities and tags:

- Finished: `Priority: default`, `Tags: white_check_mark`
- Failed or blocked: `Priority: high`, `Tags: warning`
- Needs information or a decision: `Priority: high`, `Tags: question`
- Slow, still working: `Priority: low`, `Tags: hourglass`
- Heads-up: `Priority: default`, `Tags: information_source`
- Resumed: `Priority: low`, `Tags: arrow_forward`

## Rules

- Notifications are best effort. Never fail a task because ntfy is unreachable.
- Never put the token in the Nix store or a commit.
- The automatic extension covers the standard lifecycle. Use a manual message
  only for a state change the user would act on, or when they explicitly ask to
  be notified.
