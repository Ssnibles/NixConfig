/**
 * Custom header extension.
 *
 * Replaces pi's built-in startup header with a small dashboard card: the pi
 * mascot, the session it is running in (model, working directory, thinking
 * level) and the keys worth knowing when the session starts. The model and
 * thinking rows follow `/model` and the thinking selector while the session
 * is open.
 *
 * Loaded via `--extension` by the pi-agent NixOS module.
 */

import type { ExtensionAPI, Theme } from "@earendil-works/pi-coding-agent";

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

// Pad with spaces on the right to reach `width` visible columns.
function padTo(text: string, width: number): string {
	return text + " ".repeat(Math.max(0, width - displayWidth(text)));
}

// Shorten an absolute path so it fits beside the mascot.
function shortenPath(path: string): string {
	const home = process.env.HOME;
	return home && path.startsWith(home) ? `~${path.slice(home.length)}` : path;
}

// The pi character: two eyes over a wide crossbar, with the legs running down
// the left of the card beside the session details.
const MASCOT_WIDTH = 16;

function getPiMascot(theme: Theme): string[] {
	const BLOCK = "█";
	const accent = (text: string) => theme.fg("accent", text);
	const eye = `${theme.fg("text", BLOCK)}${theme.fg("dim", "▌")}`;
	const leg = `     ${accent(BLOCK.repeat(2))}    ${accent(BLOCK.repeat(2))}`;

	return [
		`     ${eye}  ${eye}`,
		`  ${accent(BLOCK.repeat(14))}`,
		leg,
		leg,
		leg,
	];
}

interface HeaderDetails {
	model?: string;
	cwd: string;
	thinking?: string;
}

const INDENT = 2;
const GAP = 4;
const LABEL_WIDTH = 8;
const INSET = 1;

// Blank rows inside the card's top and bottom edges.
function insetRows(inner: number, border: (text: string) => string): string[] {
	return Array.from(
		{ length: INSET },
		() => border("│") + " ".repeat(Math.max(0, inner)) + border("│"),
	);
}

function labelColumn(theme: Theme, name: string): string {
	return theme.fg("dim", padTo(name, LABEL_WIDTH));
}

// Long paths read better with the leaf kept, so elide their start instead of
// their end.
function fitValue(name: string, value: string, width: number): string {
	if (name !== "cwd") return truncate(value, width);
	if (displayWidth(value) <= width) return value;
	return width > 1 ? `…${value.slice(1 - width)}` : "…";
}

function detailsOf(details: HeaderDetails): [string, string][] {
	const rows: [string, string][] = [["model", details.model ?? "no model"], ["cwd", details.cwd]];
	if (details.thinking) rows.push(["thinking", details.thinking]);
	return rows;
}

function keyHints(theme: Theme): string {
	const key = (text: string) => theme.fg("text", text);
	const word = (text: string) => theme.fg("dim", text);
	const sep = theme.fg("borderMuted", " · ");
	return [
		key("/"),
		word(" commands"),
		sep,
		key("!"),
		word(" bash"),
		sep,
		key("ctrl+c"),
		word(" interrupt"),
	].join("");
}

// Build the dashboard card: mascot on the left, session details beside it, and
// the key hints sharing the bottom edge.
function renderHeader(theme: Theme, details: HeaderDetails, width: number): string[] {
	const inner = Math.max(0, width - 2);
	const detailsColumn = INDENT + MASCOT_WIDTH + GAP;
	const detailsWidth = inner - detailsColumn;
	const available = detailsWidth - 1;
	const border = (text: string) => theme.fg("borderMuted", text);
	const rows = detailsOf(details);

	// Too narrow for the mascot and a readable value column: fall back to a
	// plain list so the header never overflows.
	if (available < LABEL_WIDTH + 12) {
		const label = (name: string) => theme.fg("dim", `${padTo(name, LABEL_WIDTH)}  `);
		return [
			truncate(
				`  ${theme.bold(theme.fg("accent", "pi"))}${theme.fg("dim", "  your AI coding companion")}`,
				width,
			),
			...rows.map(([name, value]) =>
				truncate(label(name) + theme.fg("text", fitValue(name, value, width)), width),
			),
		];
	}

	const valueWidth = available - LABEL_WIDTH - 2;
	const detailRows = rows.map(
		([name, value]) =>
			labelColumn(theme, name) + "  " + theme.fg("text", fitValue(name, value, valueWidth)),
	);

	const title = truncate(
		theme.bold(theme.fg("accent", "pi")) + theme.fg("dim", "  your AI coding companion"),
		inner - 4,
	);
	const hints = truncate(keyHints(theme), inner - 4);
	const topRule = "─".repeat(Math.max(0, inner - 3 - displayWidth(title)));
	const bottomRule = "─".repeat(Math.max(0, inner - 3 - displayWidth(hints)));

	const body = getPiMascot(theme).map((line, i) => {
		const tail = i === 0 ? "" : (detailRows[i - 1] ?? "");
		return (
			border("│") +
			" ".repeat(INDENT) +
			padTo(line, MASCOT_WIDTH) +
			" ".repeat(GAP) +
			padTo(tail, detailsWidth) +
			border("│")
		);
	});

	return [
		border("╭─ ") + title + border(` ${topRule}╮`),
		...insetRows(inner, border),
		...body,
		...insetRows(inner, border),
		border("╰─ ") + hints + border(` ${bottomRule}╯`),
	];
}

export default function (pi: ExtensionAPI) {
	const details: HeaderDetails = { cwd: "" };
	let redraw: (() => void) | undefined;

	pi.on("session_start", async (_event, ctx) => {
		if (ctx.mode !== "tui") return;

		details.cwd = shortenPath(ctx.cwd);
		details.model = ctx.model ? `${ctx.model.provider}/${ctx.model.id}` : undefined;
		details.thinking = ctx.thinkingLevel;

		ctx.ui.setHeader((tui, theme) => {
			redraw = () => tui.requestRender();

			return {
				render(width: number): string[] {
					return renderHeader(theme, details, width);
				},
				invalidate() {},
			};
		});
	});

	pi.on("model_select", async (event) => {
		details.model = `${event.model.provider}/${event.model.id}`;
		redraw?.();
	});

	pi.on("thinking_level_select", async (event) => {
		details.thinking = event.level;
		redraw?.();
	});

	// Restore pi's built-in header (handy when you want the full keybinding help).
	pi.registerCommand("builtin-header", {
		description: "Restore pi's built-in startup header",
		handler: async (_args, ctx) => {
			ctx.ui.setHeader(undefined);
			ctx.ui.notify("Built-in header restored", "info");
		},
	});
}
