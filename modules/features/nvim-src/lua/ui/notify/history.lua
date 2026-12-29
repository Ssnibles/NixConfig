-- Notification history storage and the :Notifications split.

local card = require("ui.notify.card")

local M = {}

local MAX_HISTORY = 200
local HISTORY_INDENT = 10
local items = {}

--- @param entry table
function M.record(entry)
	items[#items + 1] = entry
	if #items > MAX_HISTORY then
		table.remove(items, 1)
	end
end

--- Open the notification history in a split.
function M.open()
	local height = math.max(5, math.floor(vim.o.lines * 0.35))
	if not pcall(vim.cmd, ("botright %d split"):format(height)) then
		return
	end

	local buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_win_set_buf(0, buf)
	vim.bo[buf].buftype = "nofile"
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].filetype = "notifications"
	vim.wo.wrap = true
	vim.wo.linebreak = true
	vim.wo.breakindent = true
	-- Wrapped body lines then line up with the indented body below the header.
	vim.wo.breakindentopt = ("shift:%d"):format(HISTORY_INDENT)

	local lines = {}
	local marks = {}
	for index = #items, 1, -1 do
		local item = items[index]
		local info = card.level_info(item.level)
		local icon = item.icon or info.icon
		local label = item.label or info.label
		local group = item.group or info.group
		local time = os.date("%H:%M:%S", item.time)
		local prefix = ("%s  %s %s  "):format(time, icon, label)
		local header = vim.trim(prefix .. item.source)
		local lnum = #lines
		lines[#lines + 1] = header

		vim.list_extend(marks, card.level_marks(lnum, #time + 2, icon, label, group, #header))
		if #header > #prefix then
			marks[#marks + 1] = { line = lnum, start = #prefix, stop = #header, group = "NotifySource" }
		end

		local indent = string.rep(" ", HISTORY_INDENT)
		for _, line in ipairs(vim.split(item.message, "\n", { plain = true })) do
			lines[#lines + 1] = indent .. line
		end
		lines[#lines + 1] = ""
	end
	if #lines == 0 then
		lines = { "No notifications yet." }
	else
		lines[#lines] = nil
	end

	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	card.apply_marks(buf, marks)
	vim.bo[buf].modifiable = false
end

return M
