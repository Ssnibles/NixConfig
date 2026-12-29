-- Statusline icons. File and filetype icons come from mini.icons, the rest are
-- fixed Nerd Font glyphs.

local util = require("ui.statusline.util")

local M = {
	git = "󰊢",
	error = "󰅚",
	warn = "󰀦",
	search = "󰍉",
	dap = "󰃤",
	macro = "󰑋",
	selection = "×",
	warn_fmt = "⚠",
}

--- @param name string
--- @param filetype string
--- @return string|nil icon
--- @return string|nil highlight
function M.file(name, filetype)
	local icons = require("mini.icons")
	if name ~= "" then
		return icons.get("file", name)
	end
	return icons.get("filetype", filetype)
end

--- Highlighted icon for a buffer, ready to place in a statusline string.
--- @param name string Buffer name
--- @param filetype string
--- @param fallback string Group used when mini.icons has no highlight
--- @return string
function M.file_icon(name, filetype, fallback)
	local icon, highlight = M.file(name, filetype)
	if not icon or icon == "" then
		return ""
	end
	return ("%%#%s#%s %%#%s#"):format(highlight or fallback, util.escape(icon), fallback)
end

return M
