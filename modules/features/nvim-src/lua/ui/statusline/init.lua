-- Statusline in the style of the old zline setup, built on the native
-- 'statusline' expression. The command line is not rendered here; ui2 owns it.

local context = require("ui.statusline.context")
local filename = require("ui.statusline.filename")
local icons = require("ui.statusline.icons")
local info = require("ui.statusline.info")
local mode = require("ui.statusline.mode")
local util = require("ui.statusline.util")

local M = {}

local SEPARATOR = "%#StlSep#│%#StlBar#"

-- A component returns its own text, highlight switches and internal padding,
-- starting with one space. The assembly resets to StlBar after each one and
-- puts a subtle separator between present segments.
local function render_parts(parts, skip_first_separator)
	local output = {}
	local total = 0
	local count = 0
	local previous_ends_space = false
	for _, component in ipairs(parts) do
		local text = component()
		if text then
			if count > 0 and not (skip_first_separator and count == 1) then
				if previous_ends_space then
					output[#output + 1] = SEPARATOR
					total = total + 1
				else
					output[#output + 1] = " " .. SEPARATOR
					total = total + 2
				end
			end
			output[#output + 1] = text .. "%#StlBar#"
			total = total + util.width(text)
			previous_ends_space = text:sub(-1) == " "
			count = count + 1
		end
	end
	return table.concat(output), total
end

local function inactive(win)
	local buf = vim.api.nvim_win_get_buf(win)
	local name = vim.api.nvim_buf_get_name(buf)
	local path = name ~= "" and vim.fn.fnamemodify(name, ":~:.") or "[No Name]"
	local icon = icons.file_icon(name, vim.bo[buf].filetype, "StlBarNC")
	local cursor = vim.api.nvim_win_get_cursor(win)
	local column = vim.fn.virtcol({ cursor[1], cursor[2] + 1 })
	return ("%%#StlBarNC#%%< %s%s %%= %d:%d/%d %%#StlBarNC#"):format(
		icon,
		util.escape(path),
		cursor[1],
		column,
		vim.api.nvim_buf_line_count(buf)
	)
end

--- @return string
function M.render()
	local current = vim.api.nvim_get_current_win()
	local target = tonumber(vim.g.statusline_winid) or current
	if target == 0 then
		target = current
	end
	if target ~= current and vim.api.nvim_win_is_valid(target) then
		return inactive(target)
	end

	local left, left_width = render_parts({
		mode.mode,
		mode.selection,
		mode.macro,
		context.search,
		context.git,
		context.diagnostics,
	}, true)
	local right, right_width = render_parts({ info.dap, info.format_warn, info.filetype, info.position })
	local columns = vim.o.laststatus == 3 and vim.o.columns or vim.api.nvim_win_get_width(current)
	local available = math.max(10, columns - left_width - right_width - 7)
	return "%#StlBar#" .. left .. "%<" .. "%#StlFile#" .. filename.render(available) .. "%#StlBar#%=" .. right
end

vim.o.statusline = "%!v:lua.require('ui.statusline').render()"

return M
