-- Diagnostics: display settings and inline virtual text matching
-- tiny-inline-diagnostic's modern preset.

local render = require("diagnostics.render")
local styles = require("diagnostics.styles")
local util = require("util")

local M = {}

local active_name, active_style = styles.load()
local inline_enabled = true
local overlay_enabled = true

vim.diagnostic.config({
	virtual_text = false,
	underline = true,
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = "×",
			[vim.diagnostic.severity.WARN] = "▲",
			[vim.diagnostic.severity.HINT] = "•",
			[vim.diagnostic.severity.INFO] = "•",
		},
	},
	severity_sort = true,
	float = { border = "rounded", source = "if_many", max_width = 70 },
	update_in_insert = false,
})

function M.render(bufnr)
	bufnr = bufnr or vim.api.nvim_get_current_buf()
	if not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end
	if not inline_enabled or not vim.diagnostic.is_enabled({ bufnr = bufnr }) then
		render.clear_buffer(bufnr)
		return
	end

	local win = render.window_for(bufnr)
	if not win then
		render.clear_buffer(bufnr)
		return
	end
	if vim.bo[bufnr].buftype ~= "" then
		render.clear_buffer(bufnr)
		return
	end
	local mode = vim.api.nvim_get_mode().mode
	if win == vim.api.nvim_get_current_win() and (mode:match("^[iRsS]") or mode == "\19") then
		render.clear_buffer(bufnr)
		return
	end

	render.clear_buffer(bufnr)
	render.window(bufnr, win, active_style, overlay_enabled)
end

local scheduled = {}
local function schedule_render(bufnr)
	if not inline_enabled then
		return
	end
	bufnr = bufnr or vim.api.nvim_get_current_buf()
	if not bufnr or bufnr == 0 or scheduled[bufnr] then
		return
	end
	scheduled[bufnr] = true
	vim.schedule(function()
		scheduled[bufnr] = nil
		if vim.api.nvim_buf_is_valid(bufnr) then
			M.render(bufnr)
		end
	end)
end

local group = vim.api.nvim_create_augroup("UserInlineDiagnostics", { clear = true })
local function schedule_current()
	schedule_render(vim.api.nvim_get_current_buf())
end

local function schedule_visible()
	local seen = {}
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		if vim.api.nvim_win_get_config(win).relative == "" then
			local bufnr = vim.api.nvim_win_get_buf(win)
			if not seen[bufnr] then
				seen[bufnr] = true
				schedule_render(bufnr)
			end
		end
	end
end

vim.api.nvim_create_autocmd("DiagnosticChanged", {
	group = group,
	callback = function(args)
		schedule_render(args.buf)
	end,
})
vim.api.nvim_create_autocmd({
	"CursorMoved",
	"BufEnter",
	"BufWinEnter",
	"WinEnter",
	"WinScrolled",
	"TextChanged",
	"InsertEnter",
	"InsertLeave",
	"ModeChanged",
	"TabEnter",
}, {
	group = group,
	callback = schedule_current,
})
vim.api.nvim_create_autocmd({ "VimResized", "WinResized" }, {
	group = group,
	callback = schedule_visible,
})
vim.api.nvim_create_autocmd("OptionSet", {
	group = group,
	pattern = {
		"wrap",
		"tabstop",
		"number",
		"relativenumber",
		"signcolumn",
		"foldcolumn",
		"columns",
		"list",
		"listchars",
		"showbreak",
		"breakindent",
		"conceallevel",
		"smoothscroll",
		"cursorline",
		"cursorlineopt",
	},
	callback = schedule_visible,
})

--- Set the inline diagnostic style.
--- @param name "arrow"|"inline"|"minimal"
--- @return boolean
function M.set_style(name)
	local style = styles.get(name)
	if not style then
		vim.notify("Unknown diagnostic style: " .. tostring(name), vim.log.levels.WARN)
		return false
	end
	active_name = name
	active_style = style
	styles.save(name)
	render.clear_all()
	schedule_visible()
	vim.notify("Diagnostic style: " .. name)
	return true
end

--- @return string
function M.get_style()
	return active_name
end

--- Cycle through the available inline diagnostic styles.
function M.cycle_style()
	local order = styles.order()
	local index = 1
	for position, name in ipairs(order) do
		if name == active_name then
			index = position
			break
		end
	end
	M.set_style(order[(index % #order) + 1])
end

--- Switch continuation lines between overlays and virtual lines.
--- @param enabled boolean
function M.set_overlay(enabled)
	overlay_enabled = enabled
	render.clear_all()
	schedule_visible()
	util.notify_toggle("Diagnostic overlay", overlay_enabled)
end

function M.toggle_overlay()
	M.set_overlay(not overlay_enabled)
end

--- Override style glyphs or highlight specs at runtime.
--- @param options { styles?: table<string, table>, highlights?: table<string, table> }
function M.configure(options)
	options = options or {}
	styles.configure(options.styles)
	for name, spec in pairs(options.highlights or {}) do
		local ok, err = pcall(vim.api.nvim_set_hl, 0, name, spec)
		if not ok then
			vim.notify("Could not set diagnostic highlight " .. name .. ": " .. tostring(err), vim.log.levels.WARN)
		end
	end
	active_style = styles.get(active_name)
	render.clear_all()
	schedule_visible()
end

vim.api.nvim_create_user_command("DiagnosticStyle", function(args)
	if args.args == "" then
		M.cycle_style()
	else
		M.set_style(args.args)
	end
end, {
	nargs = "?",
	desc = "Set or cycle the inline diagnostic style",
	complete = function()
		return styles.order()
	end,
})

vim.api.nvim_create_user_command("DiagnosticOverlay", function(args)
	local value = args.args
	if value == "" or value == "toggle" then
		M.toggle_overlay()
	elseif value == "on" or value == "true" then
		M.set_overlay(true)
	elseif value == "off" or value == "false" then
		M.set_overlay(false)
	else
		vim.notify("Expected on, off or toggle", vim.log.levels.WARN)
	end
end, {
	nargs = "?",
	desc = "Choose overlay or virtual lines for wrapped diagnostics",
	complete = function()
		return { "on", "off", "toggle" }
	end,
})

--- Toggle diagnostics for every buffer, including the inline text.
function M.toggle()
	local enabled = not vim.diagnostic.is_enabled()
	vim.diagnostic.enable(enabled)
	if enabled then
		schedule_visible()
	else
		render.clear_all()
	end
	util.notify_toggle("Diagnostics", enabled)
end

--- Toggle the inline virtual text only.
function M.toggle_inline()
	inline_enabled = not inline_enabled
	if inline_enabled then
		schedule_visible()
	else
		render.clear_all()
	end
	util.notify_toggle("Inline diagnostics", inline_enabled)
end

return M
