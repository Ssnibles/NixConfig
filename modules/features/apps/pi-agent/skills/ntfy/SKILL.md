---
name: ntfy
description: Send Pi agent notifications through the self-hosted ntfy server, or explain the homeserver/done/pi topic split. Use when the user asks to be notified, or when a Pi task, failure or prompt needs an out-of-band message. The Pi extension already posts the standard finished, failed and waiting-for-input events.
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
- `tool_result` with `isError`: a tool failed
- `ui_prompt_start`: a questionnaire, confirm, select, editor or permission
  prompt is waiting for the user
- `ui_prompt_end`: the prompt was answered

Do not add a second notification for those events.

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
- Failed: `Priority: high`, `Tags: warning`
- Waiting for the user: `Priority: high`, `Tags: question`
- Resumed: `Priority: low`, `Tags: arrow_forward`

## Rules

- Notifications are best effort. Never fail a task because ntfy is unreachable.
- Never put the token in the Nix store or a commit.
- The automatic extension covers the standard lifecycle. Use a manual message
  only for extra context or when the user explicitly asks to be notified.
