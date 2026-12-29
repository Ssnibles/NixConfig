-- Notification card rendering shared by the float provider and history view.

local levels = vim.log.levels
local uitext = require("ui.text")
local truncate = uitext.truncate

local M = {}

local LEVELS = {
	[levels.ERROR] = { icon = "󰅚", label = "ERROR", group = "NotifyError", timeout = 8000 },
	[levels.WARN] = { icon = "󰀦", label = "WARN", group = "NotifyWarn", timeout = 5000 },
	[levels.INFO] = { icon = "󰋼", label = "INFO", group = "NotifyInfo", timeout = 3500 },
	[levels.DEBUG] = { icon = "󰃤", label = "DEBUG", group = "NotifyDebug", timeout = 2500 },
	[levels.TRACE] = { icon = "󰌵", label = "TRACE", group = "NotifyTrace", timeout = 2000 },
}

local WIDTH = 48
local MARGIN = 1
local MAX_LINES = 6
local NS = vim.api.nvim_create_namespace("user_notify")

M.LEVELS = LEVELS
M.WIDTH = WIDTH
M.MARGIN = MARGIN
M.NS = NS

--- Stop and close a notification timer safely.
--- @param timer uv.uv_timer_t?
function M.stop_timer(timer)
	if timer then
		pcall(timer.stop, timer)
		pcall(timer.close, timer)
	end
end

--- @param level integer
--- @return table
function M.level_info(level)
	return LEVELS[level] or LEVELS[levels.INFO]
end

--- Apply line and range highlights collected by render() or the history view.
--- @param buf integer
--- @param marks table[]
function M.apply_marks(buf, marks)
	for _, mark in ipairs(marks) do
		if mark.line_hl then
			vim.api.nvim_buf_set_extmark(buf, NS, mark.line, 0, { line_hl_group = mark.group })
		else
			vim.api.nvim_buf_set_extmark(buf, NS, mark.line, mark.start, {
				end_col = mark.stop,
				hl_group = mark.group,
			})
		end
	end
end

--- Marks that colour the level icon and its label in a header line. `limit` is
--- the byte end of the header, since an extmark past the line is an error.
--- @param line integer
--- @param start integer Byte offset of the icon
--- @param icon string
--- @param label string
--- @param group string
--- @param limit integer
--- @return table[]
function M.level_marks(line, start, icon, label, group, limit)
	local marks = {}
	local function add(from, text)
		if from < limit then
			marks[#marks + 1] = { line = line, start = from, stop = math.min(from + #text, limit), group = group }
		end
	end
	add(start, icon)
	add(start + #icon + 1, label)
	return marks
end

--- Render one notification block. The icon and label are coloured whether or
--- not there is a source, since core messages carry no module name.
--- @param source string
--- @param level integer
--- @param message string
--- @param width integer
--- @param style table?
--- @return string[] lines
--- @return table[] marks
function M.render(source, level, message, width, style)
	style = style or {}
	local info = M.level_info(level)
	local icon = style.icon or info.icon
	local group = style.group or info.group
	local label = style.label or info.label
	if style.count and style.count > 1 then
		label = ("%s ×%d"):format(label, style.count)
	end

	local prefix = (" %s %s  "):format(icon, label)
	-- One cell of padding on the right, like the body and the rule.
	local header = truncate(prefix .. source, width - 1)
	local lines = { header, " " .. string.rep("─", math.max(width - 1, 1)) }
	local body = uitext.wrap(message, width - 2)
	if #body > MAX_LINES then
		local hidden = #body - (MAX_LINES - 1)
		body = vim.list_slice(body, 1, MAX_LINES - 1)
		body[#body + 1] = ("… %d more lines"):format(hidden)
	end
	for _, line in ipairs(body) do
		lines[#lines + 1] = " " .. line
	end

	local marks = vim.list_extend(
		{ { line = 1, group = "NotifySeparator", line_hl = true } },
		M.level_marks(0, 1, icon, label, group, #header)
	)
	if #header > #prefix then
		marks[#marks + 1] = { line = 0, start = #prefix, stop = #header, group = "NotifySource" }
	end
	return lines, marks
end

--- Card width for the current editor size.
--- @return integer
function M.card_width()
	return math.max(1, math.min(WIDTH, vim.o.columns - 2 * MARGIN - 2))
end

return M
