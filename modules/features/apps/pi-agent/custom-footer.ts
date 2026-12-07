/**
 * Custom footer extension.
 *
 * Replaces pi's built-in footer with a single status line in the same style as
 * the startup card: where the session is on the left, and the model, thinking
 * level, tokens, cost and context usage on the right. Totals are rebuilt only
 * when the session grows, so redrawing stays cheap.
 *
 * Loaded via `--extension` by the pi-agent NixOS module.
 */

import type { ExtensionAPI, ExtensionContext, Theme } from "@earendil-works/pi-coding-agent";

const ANSI = /\x1b\[[0-9;]*m/g;

// Visible width of a string, ignoring colour codes.
function displayWidth(text: string): number {
	return [...text.replace(ANSI, "")].length;
}

// Cut a string to `width` visible columns, keeping colour codes intact.
function truncate(text: string, width: number): string {
	if (width <= 0) return "";
	if (displayWidth(text) <= width) return text;
	if (width === 1) return "…";

	let out = "";
	let columns = 0;
	let opened = false;
	for (let i = 0; i < text.length; i++) {
		if (text[i] === "\x1b") {
			const escape = /^\x1b\[[0-9;]*m/.exec(text.slice(i));
			if (escape) {
				out += escape[0];
				opened = true;
				i += escape[0].length - 1;
				continue;
			}
		}
		if (columns === width - 1) break;
		out += text[i];
		columns++;
	}
	return `${out}…${opened ? "\x1b[0m" : ""}`;
}

// Token counts stay readable when they run into the millions.
function formatTokens(count: number): string {
	if (count < 1000) return `${count}`;
	if (count < 1_000_000) {
		const thousands = count / 1000;
		return thousands < 100 ? `${thousands.toFixed(1)}k` : `${Math.round(thousands)}k`;
	}
	const millions = count / 1_000_000;
	return millions < 100 ? `${millions.toFixed(1)}M` : `${Math.round(millions)}M`;
}

// Sub-cent sessions still show a non-zero cost.
function formatCost(cost: number): string {
	return cost < 0.01 ? cost.toFixed(4) : cost.toFixed(3);
}

function shortenPath(path: string): string {
	const home = process.env.HOME;
	return home && path.startsWith(home) ? `~${path.slice(home.length)}` : path;
}

interface FooterState {
	cwd: string;
	branch?: string;
	session?: string;
	model?: string;
	thinking?: string;
	tokensIn: number;
	tokensOut: number;
	cost: number;
	contextPercent: number | null;
	contextWindow: number;
}

const GROUP_GAP = "   ";

// Build one status line: session location on the left, live stats on the right.
function renderFooter(theme: Theme, state: FooterState, width: number): string {
	const sep = theme.fg("borderMuted", " · ");

	const location = [
		theme.fg("muted", state.cwd),
		state.branch ? theme.fg("dim", state.branch) : "",
		state.session ? theme.fg("dim", state.session) : "",
	].filter((part) => part !== "");

	const model = state.model ?? "no model";
	const groups = [
		state.thinking
			? theme.fg("text", model) + sep + theme.fg("muted", state.thinking)
			: theme.fg("text", model),
	];

	const tokens = [
		state.tokensIn ? `↑${formatTokens(state.tokensIn)}` : "",
		state.tokensOut ? `↓${formatTokens(state.tokensOut)}` : "",
	]
		.filter((part) => part !== "")
		.join(" ");
	if (tokens) groups.push(theme.fg("muted", tokens));
	if (state.cost) groups.push(theme.fg("muted", `$${formatCost(state.cost)}`));

	// Context usage turns amber past 70% and red past 90%, as pi's own footer does.
	const percent = state.contextPercent;
	const context =
		state.contextWindow > 0
			? `${percent === null ? "?" : percent.toFixed(1)}%/${formatTokens(state.contextWindow)}`
			: "?";
	const contextColor =
		percent !== null && percent > 90 ? "error" : percent !== null && percent > 70 ? "warning" : "muted";
	groups.push(theme.fg(contextColor, context));

	const right = groups.join(GROUP_GAP);
	if (displayWidth(right) >= width) return truncate(right, width);

	// Keep as much of the location as fits, dropping the least useful parts
	// first, so a narrow terminal does not end on a dangling separator.
	const room = width - displayWidth(right) - 2;
	let left = "";
	for (const part of location) {
		const candidate = left === "" ? part : left + sep + part;
		if (displayWidth(candidate) <= room) {
			left = candidate;
		} else {
			if (left === "") left = truncate(part, room);
			break;
		}
	}

	const gap = Math.max(2, width - displayWidth(left) - displayWidth(right));
	return left + " ".repeat(gap) + right;
}

export default function (pi: ExtensionAPI) {
	const state: FooterState = { cwd: "", tokensIn: 0, tokensOut: 0, cost: 0, contextPercent: null, contextWindow: 0 };
	let redraw: (() => void) | undefined;
	let session: ExtensionContext | undefined;
	let totalsKey = -1;

	// Totals cover the whole session, including turns before a compaction.
	// Entries only ever append, so the entry count is enough to invalidate.
	function collect(ctx: ExtensionContext): void {
		state.cwd = shortenPath(ctx.sessionManager.getCwd());
		state.session = ctx.sessionManager.getSessionName();

		const entries = ctx.sessionManager.getEntries();
		if (entries.length !== totalsKey) {
			totalsKey = entries.length;
			state.tokensIn = 0;
			state.tokensOut = 0;
			state.cost = 0;
			for (const entry of entries) {
				if (entry.type === "message" && entry.message.role === "assistant") {
					state.tokensIn += entry.message.usage.input;
					state.tokensOut += entry.message.usage.output;
					state.cost += entry.message.usage.cost.total;
				} else if (entry.type === "usage") {
					state.tokensIn += entry.usage.input;
					state.tokensOut += entry.usage.output;
					state.cost += entry.usage.cost.total;
				} else if ((entry.type === "compaction" || entry.type === "branch_summary") && entry.usage) {
					state.tokensIn += entry.usage.input;
					state.tokensOut += entry.usage.output;
					state.cost += entry.usage.cost.total;
				}
			}
		}

		const usage = ctx.getContextUsage();
		state.contextPercent = usage?.percent ?? null;
		state.contextWindow = usage?.contextWindow ?? ctx.model?.contextWindow ?? 0;
	}

	pi.on("session_start", async (_event, ctx) => {
		if (ctx.mode !== "tui") return;

		session = ctx;
		totalsKey = -1;
		state.model = ctx.model?.id;
		state.thinking = ctx.thinkingLevel;

		ctx.ui.setFooter((tui, theme, footerData) => {
			redraw = () => tui.requestRender();
			const unsubscribe = footerData.onBranchChange(() => tui.requestRender());

			return {
				dispose: unsubscribe,
				invalidate() {},
				render(width: number): string[] {
					state.branch = footerData.getGitBranch() ?? undefined;
					if (session) collect(session);
					return [renderFooter(theme, state, width)];
				},
			};
		});
	});

	pi.on("model_select", async (event) => {
		state.model = event.model.id;
		redraw?.();
	});

	pi.on("thinking_level_select", async (event) => {
		state.thinking = event.level;
		redraw?.();
	});

	// Restore pi's built-in footer (cache stats, context percentage and model).
	pi.registerCommand("builtin-footer", {
		description: "Restore pi's built-in footer",
		handler: async (_args, ctx) => {
			ctx.ui.setFooter(undefined);
			ctx.ui.notify("Built-in footer restored", "info");
		},
	});
}
