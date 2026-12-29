-- Terminal toggles. One shell buffer is reused, so its state survives hiding
-- and reopening. Picker and plugin terminal buffers are never adopted.

local filetypes = require("filetypes")
local float = require("ui.float")

local M = {}

local function is_shell(buf)
	return vim.api.nvim_buf_is_valid(buf)
		and vim.bo[buf].buftype == "terminal"
		and not filetypes.is_helper(vim.bo[buf].filetype)
end

-- The most recently used shell buffer, if there is one.
local function shell_buf()
	local best, best_used = nil, -1
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if is_shell(buf) then
			local used = vim.fn.getbufinfo(buf)[1].lastused or 0
			if used > best_used then
				best, best_used = buf, used
			end
		end
	end
	return best
end

local function open_window(position, buf)
	if position == "float" then
		return float.centred("terminal", 0.8, 0.8, buf)
	end
	if position == "right" then
		vim.cmd("belowright " .. math.floor(vim.o.columns * 0.3) .. "vsplit")
	else
		vim.cmd("belowright " .. math.floor(vim.o.lines * 0.3) .. "split")
	end
	return nil, vim.api.nvim_get_current_win()
end

--- Toggle the shared shell buffer as a bottom split, right split or float.
--- @param position "bottom"|"right"|"float"
function M.toggle(position)
	local buf = shell_buf()
	local win = buf and vim.fn.bufwinid(buf) or -1
	if win ~= -1 then
		-- Hiding the last window is an error, and there is nowhere to return to.
		if #vim.api.nvim_tabpage_list_wins(vim.api.nvim_win_get_tabpage(win)) > 1 then
			vim.api.nvim_win_hide(win)
		end
		return
	end
	local scratch, win = open_window(position, buf)
	if buf then
		if scratch ~= buf then
			vim.api.nvim_win_set_buf(win or 0, buf)
		end
	else
		vim.cmd.terminal()
		if scratch and scratch ~= vim.api.nvim_get_current_buf() and vim.api.nvim_buf_is_valid(scratch) then
			vim.api.nvim_buf_delete(scratch, { force = true })
		end
	end
	vim.cmd.startinsert()
end

vim.api.nvim_create_autocmd({ "TermOpen", "BufWinEnter" }, {
	group = vim.api.nvim_create_augroup("UserTerminal", { clear = true }),
	callback = function(ev)
		if vim.bo[ev.buf].buftype ~= "terminal" then
			return
		end
		-- The default TermOpen autocmd sets these once, in the window that opened
		-- the buffer. A buffer shown again in a new window gets the editor
		-- defaults back, so set them on every display.
		vim.wo.number = false
		vim.wo.relativenumber = false
		vim.wo.signcolumn = "no"
		vim.wo.foldcolumn = "0"
		vim.wo.wrap = false
		vim.wo.list = false
		vim.wo.cursorline = false
		vim.wo.statuscolumn = ""
		if ev.event == "TermOpen" then
			vim.cmd.startinsert()
		end
	end,
})

return M
