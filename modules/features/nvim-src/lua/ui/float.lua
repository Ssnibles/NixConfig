-- Centred floating windows for terminal programs. 'winborder' supplies the
-- rounded border, so a title is drawn without asking for one.

local M = {}

--- Open a centred float holding a scratch buffer.
--- @param title string Drawn in the top border
--- @param width_fraction number Share of the editor columns to use
--- @param height_fraction number Share of the editor lines to use
--- @param bufnr integer? Existing buffer to show instead of a scratch buffer
--- @return integer bufnr
--- @return integer winid
function M.centred(title, width_fraction, height_fraction, bufnr)
	local width = math.floor(vim.o.columns * width_fraction)
	local height = math.floor(vim.o.lines * height_fraction)
	local buf = bufnr or vim.api.nvim_create_buf(false, true)
	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		width = width,
		height = height,
		row = math.floor((vim.o.lines - height) / 2),
		col = math.floor((vim.o.columns - width) / 2),
		style = "minimal",
		title = " " .. title .. " ",
		title_pos = "center",
	})
	return buf, win
end

return M
