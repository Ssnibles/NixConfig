-- Highlight groups for the palette in theme/init.lua. Pure data: each entry is
-- a group name and its attributes.
local M = {}
local function hl(name, opts)
	vim.api.nvim_set_hl(0, name, opts)
end
--- @param c table Palette from theme/init.lua
--- @param blend fun(fg: string, bg: string, alpha: number): string
function M.set(c, blend)
	local separator = blend(c.fg, c.bg, 0.12)
	local indent = blend(c.comment, c.bg, 0.35)
	for _, g in ipairs({
		"NormalNC",
		"SignColumn",
		"StatusLine",
		"StatusLineNC",
		"WinBar",
		"WinBarNC",
		"MsgArea",
		"PmenuSbar",
		"PmenuThumb",
		"TreesitterContext",
		"TreesitterContextLineNumber",
		"TabLine",
		"TabLineFill",
		"OilNormal",
		"OilFile",
		"NeoTreeNormal",
		"NeoTreeNormalNC",
		"NeoTreeSignColumn",
		"NeoTreeStatusLine",
		"NeoTreeStatusLineNC",
	}) do
		hl(g, { link = "Normal" })
	end
	hl("NormalFloat", { link = "Normal" })
	for _, g in ipairs({
		"Pmenu",
		"BlinkCmpMenu",
		"BlinkCmpDoc",
		"BlinkCmpSignatureHelp",
		"FzfLuaNormal",
		"FzfLuaPreviewNormal",
		"FzfLuaPromptNormal",
		"FzfLuaHelpNormal",
		"MiniClueNormal",
		"NeoTreeFloatNormal",
	}) do
		hl(g, { link = "NormalFloat" })
	end
	hl("CursorLine", { bg = c.bgSubtle })
	hl("CursorLineNr", { fg = blend(c.blue, c.fg, 0.7), bold = true })
	hl("CursorColumn", { bg = c.bgSubtle })
	hl("CursorLineSign", { link = "SignColumn" })
	hl("CursorLineFold", { link = "FoldColumn" })
	hl("Visual", { bg = c.selection })
	hl("VisualNOS", { link = "Visual" })
	hl("Search", { bg = c.search })
	hl("IncSearch", { fg = c.bg, bg = c.blue })
	hl("CurSearch", { link = "IncSearch" })
	hl("Substitute", { bg = blend(c.green, c.bg, 0.15) })
	hl("MatchParen", { fg = c.blue, bold = true, bg = c.selection })
	hl("NonText", { fg = blend(c.comment, c.bg, 0.3) })
	hl("Whitespace", { fg = blend(c.comment, c.bg, 0.15) })
	hl("Conceal", { fg = c.comment })
	hl("EndOfBuffer", { fg = c.bg })
	hl("LineNr", { fg = c.comment, bg = c.bg })
	hl("LineNrAbove", { fg = c.comment })
	hl("LineNrBelow", { fg = c.comment })
	hl("WinSeparator", { fg = separator })
	hl("MsgSeparator", { link = "WinSeparator" })
	hl("GlobalBorder", { fg = c.border })
	for _, g in ipairs({
		"FloatBorder",
		"LspInfoBorder",
		"FzfLuaBorder",
		"FzfLuaPreviewBorder",
		"FzfLuaPromptBorder",
		"FzfLuaHelpBorder",
		"BlinkCmpMenuBorder",
		"BlinkCmpDocBorder",
		"BlinkCmpSignatureHelpBorder",
		"MiniClueBorder",
		"MiniClueSeparator",
		"NeoTreeFloatBorder",
	}) do
		hl(g, { link = "GlobalBorder" })
	end
	hl("FloatTitle", { fg = c.blue, bold = true })
	hl("NotifySource", { fg = c.comment })
	hl("NotifySeparator", { fg = separator })
	hl("NotifyError", { fg = c.red, bold = true })
	hl("NotifyWarn", { fg = c.yellow, bold = true })
	hl("NotifyInfo", { fg = c.blue, bold = true })
	hl("NotifyDebug", { fg = c.comment, bold = true })
	hl("NotifyTrace", { fg = c.comment })
	hl("NotifyOk", { fg = c.green, bold = true })
	hl("MsgSave", { fg = c.green, bold = true })
	for _, g in ipairs({ "LspInfoTitle", "FzfLuaTitle", "MiniClueTitle", "NeoTreeFloatTitle", "NeoTreeTitleBar" }) do
		hl(g, { link = "FloatTitle" })
	end
	hl("FloatFooter", { fg = c.comment })
	hl("FzfLuaScrollFloatEmpty", { fg = c.comment })
	hl("FzfLuaScrollFloatFull", { fg = c.blue })
	hl("FzfLuaHeaderText", { fg = c.comment })
	hl("FzfLuaHeaderBind", { fg = c.blue })
	hl("FzfLuaPath", { fg = c.comment })
	hl("FzfLuaDirPart", { fg = c.blue })
	hl("FzfLuaFilePart", { fg = c.fg })
	hl("MiniClueDescGroup", { fg = c.comment })
	hl("MiniClueNextKey", { fg = c.blue, bold = true })
	hl("MiniClueNextKeyWithPostkeys", { fg = c.blue, bold = true })
	hl("BlinkCmpMenuSelection", { fg = c.fg, bg = c.selection, bold = true })
	hl("BlinkCmpLabelMatch", { fg = c.blue, bold = true })
	hl("BlinkCmpLabelDetail", { fg = c.comment, italic = true })
	hl("BlinkCmpLabelDescription", { fg = c.comment })
	hl("BlinkCmpSource", { fg = c.comment })
	hl("BlinkCmpKind", { fg = c.comment })
	hl("BlinkCmpGhostText", { fg = c.comment })
	hl("BlinkCmpSignatureHelpActiveParameter", { fg = c.blue, bold = true })
	hl("BlinkCmpScrollBarGutter", { bg = c.bgSubtle })
	hl("BlinkCmpScrollBarThumb", { bg = blend(c.fg, c.bg, 0.25) })
	local kind_colours = {
		Field = c.purple,
		Variable = c.fg,
		Function = c.blue,
		Method = c.blue,
		Class = c.orange,
		Interface = c.green,
		Keyword = c.purple,
		Snippet = c.cyan,
		Text = c.comment,
		Struct = c.orange,
		TypeParameter = c.cyan,
		Enum = c.green,
		EnumMember = c.yellow,
		Property = c.fg,
		Constant = c.orange,
		Module = c.purple,
		Unit = c.orange,
		Value = c.fg,
		Reference = c.cyan,
		Color = c.green,
		File = c.blue,
		Folder = c.blue,
		Event = c.orange,
		Constructor = c.orange,
	}
	for kind, colour in pairs(kind_colours) do
		hl("BlinkCmpKind" .. kind, { fg = colour })
	end
	hl("PmenuSel", { fg = c.fg, bg = c.selection, bold = true })
	hl("PmenuKind", { fg = c.comment })
	hl("PmenuKindSel", { fg = c.blue })
	hl("PmenuMatch", { fg = c.blue, bold = true })
	hl("PmenuMatchSel", { fg = c.blue, bold = true })
	hl("PmenuExtra", { fg = c.comment })
	hl("DiagnosticUnderlineError", { undercurl = true, sp = c.red })
	hl("DiagnosticUnderlineWarn", { undercurl = true, sp = c.yellow })
	hl("DiagnosticUnderlineHint", { undercurl = true, sp = c.cyan })
	hl("DiagnosticUnderlineInfo", { undercurl = true, sp = c.blue })
	hl("DiagnosticUnnecessary", { underdotted = true, sp = c.comment })
	hl("DiagnosticSignError", { fg = c.red, bg = c.bg })
	hl("DiagnosticSignWarn", { fg = c.yellow, bg = c.bg })
	hl("DiagnosticSignHint", { fg = c.cyan, bg = c.bg })
	hl("DiagnosticSignInfo", { fg = c.blue, bg = c.bg })
	hl("DiagnosticSignOk", { fg = c.green, bg = c.bg })
	hl("DiagnosticVirtualTextError", { fg = c.red, bg = blend(c.red, c.bg, 0.10) })
	hl("DiagnosticVirtualTextWarn", { fg = c.yellow, bg = blend(c.yellow, c.bg, 0.10) })
	hl("DiagnosticVirtualTextHint", { fg = c.cyan, bg = blend(c.cyan, c.bg, 0.08) })
	hl("DiagnosticVirtualTextInfo", { fg = c.blue, bg = blend(c.blue, c.bg, 0.08) })
	local diagnostics = {
		Error = c.red,
		Warn = c.yellow,
		Info = c.blue,
		Hint = c.cyan,
	}
	for name, colour in pairs(diagnostics) do
		local tint = blend(colour, c.bg, 0.35)
		hl("InlineDiag" .. name, { fg = colour, bg = tint })
		hl("InlineDiagInv" .. name, { fg = tint, bg = c.bgSubtle })
		hl("InlineDiagInv" .. name .. "NoBg", { fg = tint })
		for other, other_colour in pairs(diagnostics) do
			hl("InlineDiag" .. other .. "Mix" .. name, { fg = other_colour, bg = tint })
		end
	end
	local pointer = blend(c.fg, c.bg, 0.55)
	hl("InlineDiagPointer", { fg = pointer, bg = c.bgSubtle })
	hl("InlineDiagPointerNoBg", { fg = pointer })
	hl("DiagnosticDeprecated", { strikethrough = true, sp = c.comment })
	hl("DiagnosticFloatingError", { fg = c.red })
	hl("DiagnosticFloatingWarn", { fg = c.yellow })
	hl("DiagnosticFloatingHint", { fg = c.cyan })
	hl("DiagnosticFloatingInfo", { fg = c.blue })
	hl("LspInlayHint", { fg = c.comment, bg = blend(c.fg, c.bg, 0.05), italic = true })
	hl("LspReferenceText", { bg = c.selection })
	hl("LspReferenceRead", { bg = c.selection })
	hl("LspReferenceWrite", { bg = c.selection })
	hl("LspCodeLens", { fg = c.comment })
	hl("LspCodeLensSeparator", { fg = c.comment })
	hl("LspSignatureActiveParameter", { fg = c.blue, bold = true })
	hl("@lsp.type.class", { fg = c.orange })
	hl("@lsp.type.function", { fg = c.blue })
	hl("@lsp.type.method", { fg = c.blue })
	hl("@lsp.type.parameter", { fg = c.fg, italic = true })
	hl("@lsp.type.variable", { fg = c.fg })
	hl("@lsp.type.property", { fg = c.fg })
	hl("@lsp.type.enumMember", { fg = c.yellow })
	hl("@lsp.type.keyword", { fg = c.purple })
	hl("@lsp.type.comment", { fg = c.comment, italic = true })
	hl("DiffAdd", { bg = blend(c.green, c.bg, 0.12) })
	hl("DiffDelete", { bg = blend(c.red, c.bg, 0.12) })
	hl("DiffChange", { bg = blend(c.yellow, c.bg, 0.12) })
	hl("DiffText", { bg = blend(c.blue, c.bg, 0.2) })
	hl("DiffAddGutter", { fg = c.green, bg = c.bg })
	hl("DiffDeleteGutter", { fg = c.red, bg = c.bg })
	hl("DiffChangeGutter", { fg = c.yellow, bg = c.bg })
	hl("GitSignsAdd", { fg = c.green })
	hl("GitSignsChange", { fg = c.yellow })
	hl("GitSignsDelete", { fg = c.red })
	hl("GitSignsCurrentLineBlame", { fg = c.comment, italic = true })
	hl("TabLineSel", { bg = c.bg, fg = c.fg, bold = true })
	hl("QuickFixLine", { bg = c.selection, bold = true })
	hl("ColorColumn", { bg = c.bgSubtle })
	hl("SpellBad", { undercurl = true, sp = c.red })
	hl("SpellCap", { undercurl = true, sp = c.yellow })
	hl("SpellRare", { undercurl = true, sp = c.cyan })
	hl("SpellLocal", { undercurl = true, sp = c.blue })
	hl("Folded", { fg = blend(c.blue, c.comment, 0.4), bg = blend(c.blue, c.bg, 0.07) })
	hl("FoldColumn", { fg = c.comment, bg = c.bg })
	hl("TreesitterContextSeparator", { fg = separator })
	hl("CopilotSuggestion", { fg = c.purple, italic = true })
	hl("CopilotPanelLabel", { fg = c.blue, bold = true })
	hl("CopilotPanelSelected", { fg = c.blue, bg = c.selection, bold = true })
	hl("MiniTablineFill", { bg = c.bg })
	hl("MiniTablineCurrent", { fg = c.fg, bg = c.bgSubtle, bold = true })
	hl("MiniTablineVisible", { fg = c.fg, bg = c.bg })
	hl("MiniTablineHidden", { fg = c.comment, bg = c.bg })
	hl("MiniTablineModifiedCurrent", { fg = c.yellow, bg = c.bgSubtle, bold = true })
	hl("MiniTablineModifiedVisible", { fg = c.yellow, bg = c.bg })
	hl("MiniTablineModifiedHidden", { fg = c.comment, bg = c.bg })
	hl("MiniTablineTabpagesection", { fg = c.bg, bg = c.blue, bold = true })
	hl("MiniTablineTrunc", { fg = c.comment, bg = c.bg })
	hl("MiniStarterHeader", { fg = c.blue, bold = true })
	hl("MiniStarterFooter", { fg = c.comment })
	hl("MiniStarterSection", { fg = c.blue, bold = true })
	hl("MiniStarterItem", { fg = c.fg })
	hl("MiniStarterCurrent", { fg = c.fg, bg = c.bgSubtle, bold = true })
	hl("MiniStarterItemBullet", { fg = c.blue })
	hl("MiniStarterItemPrefix", { fg = c.yellow, bold = true })
	hl("MiniStarterQuery", { fg = c.yellow, bold = true })
	hl("MiniStarterInactive", { fg = c.comment })
	hl("MiniHipatternsFixme", { fg = c.bg, bg = c.red, bold = true })
	hl("MiniHipatternsTodo", { fg = c.bg, bg = c.orange, bold = true })
	hl("MiniHipatternsNote", { fg = c.bg, bg = c.blue, bold = true })
	hl("MiniHipatternsHack", { fg = c.bg, bg = c.purple, bold = true })
	hl("MiniCursorword", { bg = c.selection })
	hl("MiniCursorwordCurrent", { bg = c.selection })
	hl("OilDir", { fg = c.blue, bold = true })
	hl("OilDirIcon", { fg = c.blue })
	hl("NeoTreeCursorLine", { link = "CursorLine" })
	hl("NeoTreeEndOfBuffer", { link = "EndOfBuffer" })
	hl("NeoTreeWinSeparator", { link = "WinSeparator" })
	hl("NeoTreeRootName", { fg = c.blue, bold = true })
	hl("NeoTreeDirectoryIcon", { fg = c.blue })
	hl("NeoTreeDirectoryName", { fg = c.blue })
	hl("NeoTreeFileName", { fg = c.fg })
	hl("NeoTreeFileNameOpened", { fg = c.fg, bold = true })
	hl("NeoTreeSymbolicLinkTarget", { fg = c.cyan })
	hl("NeoTreeIndentMarker", { fg = indent })
	hl("NeoTreeExpander", { fg = c.comment })
	hl("NeoTreeDimText", { fg = c.comment })
	hl("NeoTreeDotfile", { fg = blend(c.comment, c.bg, 0.7) })
	hl("NeoTreeHiddenByName", { link = "NeoTreeDotfile" })
	hl("NeoTreeIgnored", { link = "NeoTreeDotfile" })
	hl("NeoTreeGitIgnored", { link = "NeoTreeDotfile" })
	hl("NeoTreeModified", { fg = c.yellow })
	hl("NeoTreeMessage", { fg = c.comment })
	hl("NeoTreeBufferNumber", { fg = c.comment })
	hl("NeoTreeFileStats", { fg = c.comment })
	hl("NeoTreeFileStatsHeader", { fg = c.comment })
	hl("NeoTreeFilterTerm", { fg = c.blue, bold = true })
	hl("NeoTreeSelected", { link = "Visual" })
	hl("StlModeN", { fg = c.bg, bg = c.blue, bold = true })
	hl("StlModeI", { fg = c.bg, bg = c.green, bold = true })
	hl("StlModeV", { fg = c.bg, bg = c.purple, bold = true })
	hl("StlModeC", { fg = c.bg, bg = c.yellow, bold = true })
	hl("StlModeR", { fg = c.bg, bg = c.red, bold = true })
	hl("StlModeT", { fg = c.bg, bg = c.cyan, bold = true })
	hl("StlModeS", { fg = c.bg, bg = c.orange, bold = true })
	hl("StlGit", { fg = blend(c.blue, c.comment, 0.7) })
	hl("StlDiag", { fg = c.comment })
	hl("StlFile", { fg = c.fg })
	hl("StlFT", { fg = c.comment })
	hl("StlPos", { fg = c.comment })
	hl("StlPosTotal", { fg = blend(c.comment, c.bg, 0.6) })
	hl("StlSep", { fg = blend(c.comment, c.bg, 0.55), bg = c.bg })
	hl("NeotestPassed", { fg = c.green })
	hl("NeotestFailed", { fg = c.red })
	hl("NeotestRunning", { fg = c.yellow })
	hl("NeotestSkipped", { fg = c.cyan })
	hl("NeotestNamespace", { fg = c.purple })
	hl("NeotestFile", { fg = c.blue })
	hl("NeotestDir", { fg = c.blue })
	hl("NeotestIndent", { fg = c.comment })
	hl("NeotestExpandMarker", { fg = c.comment })
	hl("NeotestAdapterName", { fg = c.purple })
	hl("NeotestWinSelect", { fg = c.blue, bold = true })
	hl("NeotestMarked", { fg = c.orange, bold = true })
	hl("NeotestTarget", { fg = c.red })
	hl("NeotestWatching", { fg = c.yellow })
	hl("StlBar", { link = "StatusLine" })
	hl("StlBarNC", { fg = c.comment, bg = c.bg })
	hl("StlGitAdd", { link = "GitSignsAdd" })
	hl("StlGitChange", { link = "GitSignsChange" })
	hl("StlGitDelete", { link = "GitSignsDelete" })
	hl("StlDiagError", { link = "DiagnosticError" })
	hl("StlDiagWarn", { link = "DiagnosticWarn" })
	hl("StlSearch", { link = "IncSearch" })
	hl("StlWarn", { link = "WarningMsg" })
	hl("StlMacro", { link = "WarningMsg" })
	hl("StlSelection", { link = "Visual" })
	hl("StlDap", { link = "DiagnosticWarn" })
	hl("StlCmdText", { link = "StlBar" })
	hl("IblIndent", { fg = indent })
	hl("IblScope", { fg = blend(c.blue, c.comment, 0.3) })
end
return M
