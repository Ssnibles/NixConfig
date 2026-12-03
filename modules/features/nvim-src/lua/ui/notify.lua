-- Custom notifications. vim.notify is replaced, so every entry renders as its
-- own framed float in the statusline palette: a coloured icon, the level, the
-- module or client that raised it, and the wrapped message. LSP progress uses
-- the same floats with a spinner and a done mark, which replaces fidget. The
-- history lives in :Notifications because the provider no longer writes to
-- :messages.

local levels = vim.log.levels

local M = {}

local LEVELS = {
	[levels.ERROR] = { icon = "󰅚", label = "ERROR", group = "NotifyError", timeout = 8000 },
	[levels.WARN] = { icon = "󰀦", label = "WARN", group = "NotifyWarn", timeout = 5000 },
	[levels.INFO] = { icon = "󰋼", label = "INFO", group = "NotifyInfo", timeout = 3500 },
	[levels.DEBUG] = { icon = "󰃤", label = "DEBUG", group = "NotifyDebug", timeout = 2500 },
	[levels.TRACE] = { icon = "󰌵", label = "TRACE", group = "NotifyTrace", timeout = 2000 },
}

local SPINNER = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
local DONE_ICON = "󰄬"
local SPINNER_MS = 80
local DONE_TTL = 1500

local function level_info(level)
	return LEVELS[level] or LEVELS[levels.INFO]
end

local WIDTH = 48
local MARGIN = 1
local MAX_VISIBLE = 4
local MAX_LINES = 6
local MAX_TASKS = 5
local MAX_HISTORY = 200
local NS = vim.api.nvim_create_namespace("user_notify")

local active = {}
local groups = {}
local history = {}
local next_id = 0
local spinner = { frame = 0, timer = nil }

local function strwidth(text)
	return vim.fn.strdisplaywidth(text)
end

--- Keep the start of `text` within `width` display cells.
--- @param text string
--- @param width integer
--- @return string
local function truncate(text, width)
	if strwidth(text) <= width then
		return text
	end
	local chars = vim.fn.strchars(text)
	while chars > 0 and strwidth(vim.fn.strcharpart(text, 0, chars)) > math.max(width - 1, 0) do
		chars = chars - 1
	end
	return vim.fn.strcharpart(text, 0, chars) .. "…"
end

--- Wrap to `width` cells at spaces; break words that are wider than a line.
--- @param text string
--- @param width integer
--- @return string[]
local function wrap(text, width)
	local lines = {}
	for _, paragraph in ipairs(vim.split(text, "\n", { plain = true })) do
		local line = ""
		local line_width = 0
		for _, word in ipairs(vim.split(paragraph, "%s+", { trimempty = true })) do
			local word_width = strwidth(word)
			if line_width > 0 and line_width + 1 + word_width > width then
				lines[#lines + 1] = line
				line, line_width = "", 0
			end
			if word_width > width then
				local rest = word
				while strwidth(rest) > width do
					local chars = vim.fn.strchars(rest)
					while chars > 0 and strwidth(vim.fn.strcharpart(rest, 0, chars)) > width do
						chars = chars - 1
					end
					if chars == 0 then
						break
					end
					lines[#lines + 1] = vim.fn.strcharpart(rest, 0, chars)
					rest = vim.fn.strcharpart(rest, chars)
				end
				line = rest
				line_width = strwidth(rest)
			else
				line = line == "" and word or (line .. " " .. word)
				line_width = line_width + (line_width > 0 and 1 or 0) + word_width
			end
		end
		lines[#lines + 1] = line
	end
	return lines
end

--- Name of the module that called vim.notify. Wrapper frames in the Neovim
--- runtime are skipped so a plugin name or module path is reported instead.
--- @return string
local function infer_source()
	for level = 3, 8 do
		local info = debug.getinfo(level, "S")
		if not info then
			break
		end
		local source = info.short_src or ""
		if source:sub(1, 1) == "/" and not source:match("/lua/vim/_core/") then
			local plugin = source:match("/start/([^/]+)/")
			if plugin then
				return plugin
			end
			local module = source:match("/lua/(.+)%.lua$")
			if module then
				return (module:gsub("/", "."))
			end
			return vim.fn.fnamemodify(source, ":t:r")
		end
	end
	return "nvim"
end

--- Apply line and range highlights collected by render() or open_history().
--- @param buf integer
--- @param marks table[]
local function apply_marks(buf, marks)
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

--- Render one notification block.
--- @param source string
--- @param level integer
--- @param message string
--- @param width integer
--- @param style table?
--- @return string[] lines
--- @return table[] marks
local function render(source, level, message, width, style)
	local info = level_info(level)
	local icon = style and style.icon or info.icon
	local label = style and style.label or info.label
	local group = style and style.group or info.group
	local prefix = (" %s %s  "):format(icon, label)
	local room = width - strwidth(prefix)
	local text
	if room > 1 then
		text = prefix .. truncate(source, room - 1)
	else
		text = truncate(prefix .. source, width)
	end
	local header = text .. string.rep(" ", math.max(width - strwidth(text), 0))

	local separator = " " .. string.rep("─", math.max(width - 1, 1))
	local lines = { header, separator }
	local body = wrap(message, width - 2)
	if #body > MAX_LINES then
		body = vim.list_slice(body, 1, MAX_LINES)
		body[#body + 1] = "…"
	end
	for _, line in ipairs(body) do
		lines[#lines + 1] = " " .. line
	end

	local marks = {
		{ line = 0, group = "NotifyHeader", line_hl = true },
		{ line = 1, group = "NotifySeparator", line_hl = true },
	}
	if #text > #prefix then
		marks[#marks + 1] = { line = 0, start = 1, stop = 1 + #icon, group = group }
		marks[#marks + 1] = {
			line = 0,
			start = 1 + #icon + 1,
			stop = 1 + #icon + 1 + #label,
			group = group,
		}
		marks[#marks + 1] = { line = 0, start = #prefix, stop = #text, group = "NotifySource" }
	end
	return lines, marks
end

--- Bottom border row for the stack: just above the statusline.
--- @return integer
local function bottom_row()
	return vim.o.lines - MARGIN
end

local function total_height()
	local total = 0
	for _, item in ipairs(active) do
		total = total + item.height + 2
	end
	return total
end

local function position()
	local row = bottom_row()
	for index = #active, 1, -1 do
		local item = active[index]
		if vim.api.nvim_win_is_valid(item.win) then
			vim.api.nvim_win_set_config(item.win, {
				relative = "editor",
				anchor = "SE",
				row = row,
				col = math.max(vim.o.columns - MARGIN, 0),
				width = item.width,
			})
		end
		row = row - item.height - 2
	end
end

--- @param item table
--- @param max_lines integer
local function trim(item, max_lines)
	if #item.lines <= max_lines or max_lines < 3 then
		return
	end
	local lines = vim.list_slice(item.lines, 1, max_lines - 1)
	lines[#lines + 1] = " …"
	item.lines = lines
	item.height = #lines
end

--- @param item table
local function refresh_item(item)
	item.lines, item.marks = render(item.source, item.level, item.message, item.width, item.style)
	item.height = #item.lines
	if item.buf and vim.api.nvim_buf_is_valid(item.buf) then
		vim.api.nvim_buf_set_lines(item.buf, 0, -1, false, item.lines)
		vim.api.nvim_buf_clear_namespace(item.buf, NS, 0, -1)
		apply_marks(item.buf, item.marks)
	end
	if item.win and vim.api.nvim_win_is_valid(item.win) and vim.api.nvim_win_get_height(item.win) ~= item.height then
		vim.api.nvim_win_set_config(item.win, { height = item.height })
	end
end

--- @param group table
--- @return boolean
local function group_running(group)
	for _, task in pairs(group.tasks) do
		if not task.done then
			return true
		end
	end
	return false
end

local function spinner_style()
	return { icon = SPINNER[(spinner.frame % #SPINNER) + 1], label = "LSP", group = "NotifyInfo" }
end

local function done_style()
	return { icon = DONE_ICON, label = "LSP", group = "NotifyOk" }
end

--- @param group table
--- @return string
local function group_text(group)
	local lines = {}
	for index, key in ipairs(group.order) do
		if index > MAX_TASKS then
			lines[#lines + 1] = ("… %d more"):format(#group.order - MAX_TASKS)
			break
		end
		local task = group.tasks[key]
		if task then
			local text = task.title or ""
			if task.message and task.message ~= "" and task.message ~= task.title then
				text = text ~= "" and (text .. ": " .. task.message) or task.message
			end
			if task.percentage and not task.done then
				text = ("%s (%d%%)"):format(text, math.floor(task.percentage))
			end
			lines[#lines + 1] = text ~= "" and text or "working..."
		end
	end
	return table.concat(lines, "\n")
end

--- @param group table
local function refresh_group(group)
	local item = group.item
	if not item or not vim.api.nvim_win_is_valid(item.win) then
		return
	end
	item.message = group_text(group)
	item.style = group_running(group) and spinner_style() or done_style()
	refresh_item(item)
	position()
end

local function running_progress()
	for _, group in pairs(groups) do
		if group.item and group_running(group) then
			return true
		end
	end
	return false
end

local function stop_spinner()
	if spinner.timer then
		pcall(spinner.timer.stop, spinner.timer)
		pcall(spinner.timer.close, spinner.timer)
		spinner.timer = nil
	end
end

local function start_spinner()
	if spinner.timer then
		return
	end
	spinner.timer = vim.uv.new_timer()
	spinner.timer:start(
		0,
		SPINNER_MS,
		vim.schedule_wrap(function()
			spinner.frame = spinner.frame + 1
			local any = false
			for _, group in pairs(groups) do
				if group.item and group_running(group) then
					any = true
					group.item.style = spinner_style()
					refresh_item(group.item)
				end
			end
			if not any then
				stop_spinner()
			end
		end)
	)
end

--- @param id integer
--- @param redraw boolean?
local function close_item(id, redraw)
	for index, item in ipairs(active) do
		if item.id == id then
			table.remove(active, index)
			if item.timer then
				pcall(item.timer.stop, item.timer)
				pcall(item.timer.close, item.timer)
			end
			if item.win and vim.api.nvim_win_is_valid(item.win) then
				vim.api.nvim_win_close(item.win, true)
			end
			if item.buf and vim.api.nvim_buf_is_valid(item.buf) then
				vim.api.nvim_buf_delete(item.buf, { force = true })
			end
			if item.group then
				local group = item.group
				if groups[group.client_id] == group then
					groups[group.client_id] = nil
				end
				if group.timer then
					pcall(group.timer.stop, group.timer)
					pcall(group.timer.close, group.timer)
					group.timer = nil
				end
				if not running_progress() then
					stop_spinner()
				end
			end
			if redraw ~= false then
				position()
			end
			return
		end
	end
end

--- Drop the oldest notification first, so progress cards are not pushed out by
--- ordinary messages that arrive in the same burst.
local function drop_one()
	for index, item in ipairs(active) do
		if not item.group then
			close_item(item.id, false)
			return
		end
	end
	close_item(active[1].id, false)
end

local function fit()
	local max_height = bottom_row() + 1
	while #active > 1 and (#active > MAX_VISIBLE or total_height() > max_height) do
		drop_one()
	end
	if #active > 0 then
		trim(active[#active], max_height - 2)
	end
end

--- @param item table
local function open_item(item)
	item.buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_buf_set_lines(item.buf, 0, -1, false, item.lines)
	apply_marks(item.buf, item.marks)
	item.win = vim.api.nvim_open_win(item.buf, false, {
		relative = "editor",
		anchor = "SE",
		row = bottom_row(),
		col = math.max(vim.o.columns - MARGIN, 0),
		width = item.width,
		height = item.height,
		style = "minimal",
		border = "rounded",
		zindex = 60,
		focusable = false,
		noautocmd = true,
	})
	vim.wo[item.win].winhighlight = "Normal:NormalFloat,FloatBorder:GlobalBorder"
	vim.wo[item.win].winblend = 0
	vim.wo[item.win].wrap = false
	vim.wo[item.win].cursorline = false
end

--- @param source string
--- @param level integer
--- @param message string
--- @param style table?
--- @param opts table?
--- @return table
local function add_item(source, level, message, style, opts)
	opts = opts or {}
	local width = math.max(10, math.min(WIDTH, vim.o.columns - 2 * MARGIN - 2))
	local lines, marks = render(source, level, message, width, style)

	next_id = next_id + 1
	local item = {
		id = next_id,
		source = source,
		level = level,
		message = message,
		style = style,
		width = width,
		lines = lines,
		marks = marks,
		height = #lines,
		group = opts.group,
	}
	open_item(item)
	table.insert(active, item)

	if not opts.group then
		local timeout = math.min(level_info(level).timeout + math.max(0, #lines - 3) * 250, 15000)
		item.timer = vim.defer_fn(function()
			close_item(item.id)
		end, timeout)
	end

	fit()
	position()
	return item
end

local function reflow()
	local width = math.max(10, math.min(WIDTH, vim.o.columns - 2 * MARGIN - 2))
	for _, item in ipairs(active) do
		if item.width ~= width then
			item.width = width
			refresh_item(item)
		end
	end
end

local function refit()
	reflow()
	fit()
	position()
end

--- @param source string
--- @param level integer
--- @param message string
--- @param style table?
local function show(source, level, message, style)
	if vim.o.columns < 20 or vim.o.lines < 8 then
		return
	end

	add_item(source, level, message, style)
end

--- @param client_id integer
local function close_group(client_id)
	local group = groups[client_id]
	if not group then
		return
	end
	groups[client_id] = nil
	if group.timer then
		pcall(group.timer.stop, group.timer)
		pcall(group.timer.close, group.timer)
		group.timer = nil
	end
	if group.item then
		close_item(group.item.id)
	end
end

--- @param args table
local function on_progress(args)
	local params = args.data.params
	local value = params.value
	if type(value) ~= "table" or not value.kind then
		return
	end
	local client_id = args.data.client_id
	local client = vim.lsp.get_client_by_id(client_id)
	local source = client and client.name or ("client " .. client_id)
	local key = tostring(params.token)
	local group = groups[client_id]

	if value.kind == "begin" or (not group and value.kind == "report") then
		if not group then
			group = { client_id = client_id, tasks = {}, order = {} }
			groups[client_id] = group
		end
		if group.timer then
			pcall(group.timer.stop, group.timer)
			pcall(group.timer.close, group.timer)
			group.timer = nil
		end
		if not group.tasks[key] then
			group.order[#group.order + 1] = key
		end
		group.tasks[key] = {
			title = value.title,
			message = value.message,
			percentage = value.percentage,
			done = false,
		}
		if not group.item or not vim.api.nvim_win_is_valid(group.item.win) then
			group.item = add_item(source, levels.INFO, group_text(group), spinner_style(), { group = group })
		else
			group.item.source = source
			refresh_group(group)
		end
		start_spinner()
		return
	end

	if not group or not group.tasks[key] then
		return
	end

	local task = group.tasks[key]
	if value.kind == "end" then
		group.tasks[key] = nil
		for index, k in ipairs(group.order) do
			if k == key then
				table.remove(group.order, index)
				break
			end
		end
		if #group.order == 0 then
			group.item.message = "done"
			group.item.style = done_style()
			refresh_item(group.item)
			position()
			group.timer = vim.defer_fn(function()
				close_group(client_id)
			end, DONE_TTL)
			if not running_progress() then
				stop_spinner()
			end
		else
			refresh_group(group)
		end
		return
	end

	task.title = value.title or task.title
	task.message = value.message or task.message
	task.percentage = value.percentage or task.percentage
	refresh_group(group)
end

--- @param source string
--- @param level integer
--- @param message string
--- @param style table?
local function record(source, level, message, style)
	history[#history + 1] = {
		source = source,
		level = level,
		message = message,
		time = os.time(),
		icon = style and style.icon,
		label = style and style.label,
		group = style and style.group,
	}
	if #history > MAX_HISTORY then
		table.remove(history, 1)
	end
end

--- Replace the default provider.
--- @param message string
--- @param level integer?
--- @param opts table?
function M.notify(message, level, opts)
	if level == levels.OFF then
		return
	end
	level = LEVELS[level] and level or levels.INFO
	if type(opts) ~= "table" then
		opts = {}
	end

	local source = opts.title
	if source == false then
		source = ""
	elseif type(source) ~= "string" or source == "" then
		source = infer_source()
	end
	source = source:gsub("[\r\n\t]+", " ")
	message = tostring(message)

	local style
	if opts.icon or opts.label or opts.group then
		style = { icon = opts.icon, label = opts.label, group = opts.group }
	end
	record(source, level, message, style)

	-- Window APIs are not allowed in fast events, and LSP handlers notify from
	-- them.
	if vim.in_fast_event() then
		vim.schedule(function()
			show(source, level, message, style)
		end)
	else
		show(source, level, message, style)
	end
end

vim.notify = M.notify

vim.api.nvim_create_autocmd("VimResized", {
	group = vim.api.nvim_create_augroup("UserNotify", { clear = true }),
	callback = function()
		vim.schedule(refit)
	end,
})

vim.api.nvim_create_autocmd("LspProgress", {
	group = "UserNotify",
	callback = function(args)
		vim.schedule(function()
			on_progress(args)
		end)
	end,
})

vim.api.nvim_create_autocmd("LspDetach", {
	group = "UserNotify",
	callback = function(args)
		close_group(args.data.client_id)
	end,
})

--- Open the notification history in a split.
function M.open_history()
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

	local lines = {}
	local marks = {}
	for index = #history, 1, -1 do
		local item = history[index]
		local info = level_info(item.level)
		local icon = item.icon or info.icon
		local label = item.label or info.label
		local group = item.group or info.group
		local time = os.date("%H:%M:%S", item.time)
		local prefix = ("%s  %s %s  "):format(time, icon, label)
		local header = prefix .. item.source
		local lnum = #lines
		lines[#lines + 1] = header

		marks[#marks + 1] = { line = lnum, group = "NotifyHeader", line_hl = true }
		local icon_start = #time + 2
		marks[#marks + 1] = {
			line = lnum,
			start = icon_start,
			stop = icon_start + #icon,
			group = group,
		}
		local label_start = icon_start + #icon + 1
		marks[#marks + 1] = {
			line = lnum,
			start = label_start,
			stop = label_start + #label,
			group = group,
		}
		if #header > #prefix then
			marks[#marks + 1] = { line = lnum, start = #prefix, stop = #header, group = "NotifySource" }
		end

		for _, line in ipairs(vim.split(item.message, "\n", { plain = true })) do
			lines[#lines + 1] = "        " .. line
		end
		lines[#lines + 1] = ""
	end
	if #lines == 0 then
		lines = { "No notifications yet." }
	else
		lines[#lines] = nil
	end

	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	apply_marks(buf, marks)
	vim.bo[buf].modifiable = false
end

vim.api.nvim_create_user_command("Notifications", M.open_history, { desc = "Show notification history" })

return M
