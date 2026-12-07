import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Send Pi lifecycle notifications to the self-hosted ntfy server.
//
// The shell exports NTFY_PI_URL, NTFY_PI_TOPIC and NTFY_PI_TOKEN from sops.
// Notifications are best effort: a failure must never break the agent.
const ntfyUrl = process.env.NTFY_PI_URL ?? "https://ntfy.ssnibles.xyz";
const ntfyTopic = process.env.NTFY_PI_TOPIC ?? "pi";
const ntfyToken = process.env.NTFY_PI_TOKEN ?? "";

async function notify(
  title: string,
  body: string,
  priority: "min" | "low" | "default" | "high" | "max" = "default",
  tags = "robot",
  signal?: AbortSignal,
): Promise<void> {
  if (!ntfyToken) return;

  try {
    await fetch(`${ntfyUrl}/${ntfyTopic}`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${ntfyToken}`,
        Title: title,
        Priority: priority,
        Tags: tags,
      },
      body: body.slice(0, 3500),
      signal,
    });
  } catch {
    // Notifications must not interfere with the task.
  }
}

export default function (pi: ExtensionAPI) {
  // agent_settled is final: Pi will not auto-retry or continue on its own.
  // The event cannot tell a good outcome from a bad one, so the skill asks the
  // agent to send a manual message when the work did not actually succeed.
  pi.on("agent_settled", async (event, ctx) => {
    if (event.aborted) {
      await notify(
        "Pi stopped",
        `Run aborted in ${ctx.cwd}`,
        "default",
        "warning",
        ctx.signal,
      );
      return;
    }

    await notify(
      "Pi finished",
      `Run finished in ${ctx.cwd}`,
      "default",
      "white_check_mark",
      ctx.signal,
    );
  });

  // Questionnaires, confirmations, selects, editors and permission gates.
  pi.on("ui_prompt_start", async (event) => {
    const title = event.title ? `Pi needs you: ${event.title}` : "Pi needs your input";
    await notify(
      title,
      `Waiting for ${event.kind} input.`,
      "high",
      "question",
      undefined,
    );
  });

  pi.on("ui_prompt_end", async () => {
    await notify(
      "Pi is running again",
      "The prompt was answered.",
      "low",
      "arrow_forward",
      undefined,
    );
  });
}
