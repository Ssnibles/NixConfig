-- Filetype mappings for Neovim, plus the pane table shared by the pickers,
-- the terminal toggle and the statusline.

local M = {}

-- Filetypes Neovim does not detect on its own. Everything else comes from the
-- built-in table: `.qml` already maps to `qml`.
vim.filetype.add({
	extension = {
		http = "http",
		mdx = "markdown.mdx",
		rest = "http",
	},
})

-- Panes hold pickers, tool panes and plugin UIs rather than editor buffers.
-- One entry per filetype, so a new pane is added in one place: `helper` keeps
-- it out of buffer pickers, flash and the terminal toggle, `close` gives it
-- `q` and `<Esc>`, and `label` is the statusline header.
local panes = {
	checkhealth = { close = true, label = "HEALTH" },
	fzf = { helper = true },
	["grug-far"] = { close = true, helper = true, label = "GRUG-FAR" },
	help = { close = true, helper = true, label = "HELP" },
	jj = { helper = true },
	["lsp-health"] = { close = true, helper = true, label = "LSP HEALTH" },
	man = { close = true, label = "MAN" },
	ministarter = { helper = true, label = "START" },
	["neo-tree"] = { helper = true, label = "NEO-TREE" },
	["neotest-output"] = { helper = true, label = "TEST OUTPUT" },
	["neotest-output-panel"] = { helper = true, label = "TEST OUTPUT" },
	["neotest-summary"] = { helper = true, label = "TESTS" },
	notifications = { close = true, label = "NOTIFICATIONS" },
	oil = { close = true, helper = true, label = "OIL" },
	qf = { close = true, helper = true, label = "QUICKFIX" },
}

--- @param filetype string
--- @return table|nil
local function pane(filetype)
	if panes[filetype] then
		return panes[filetype]
	end
	-- grug-far uses a suffixed filetype for its window subtypes.
	if filetype:find("^grug%-far") then
		return panes["grug-far"]
	end
end

--- True for a pane, which is never an editor buffer.
--- @param filetype string
--- @return boolean
function M.is_helper(filetype)
	local entry = pane(filetype)
	return entry ~= nil and entry.helper == true
end

--- True for a pane that `q` and `<Esc>` close.
--- @param filetype string
--- @return boolean
function M.closes_with_q(filetype)
	local entry = pane(filetype)
	return entry ~= nil and entry.close == true
end

--- Statusline header for a pane, or nil when it has none.
--- @param filetype string
--- @return string|nil
function M.pane_label(filetype)
	local entry = pane(filetype)
	return entry and entry.label
end

return M
