-- Leap jumps, limited to ordinary editor windows.

local filetypes = require("filetypes")
local leap = require("leap")
local leap_user = require("leap.user")
local treesitter = require("leap.treesitter")

local M = {}

--- True when `win` is an ordinary editor window: not a float and not a plugin
--- pane, so leap does not label pickers or tool panes.
--- @param win integer?
--- @return boolean
function M.is_main_editor(win)
	local w = win or vim.api.nvim_get_current_win()
	local buf = vim.api.nvim_win_get_buf(w)
	if vim.bo[buf].buftype ~= "" or filetypes.is_helper(vim.bo[buf].filetype) then
		return false
	end
	return vim.api.nvim_win_get_config(w).relative == ""
end

local function editor_windows()
	local windows = { vim.api.nvim_get_current_win() }
	for _, win in ipairs(leap_user.get_enterable_windows()) do
		if M.is_main_editor(win) then
			windows[#windows + 1] = win
		end
	end
	return windows
end

--- Leap to a two-character pattern in this or another editor window.
function M.jump()
	leap.leap({ windows = editor_windows() })
end

--- Select a treesitter node under the cursor by label.
function M.treesitter()
	treesitter.select()
end

return M
