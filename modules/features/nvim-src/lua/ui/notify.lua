-- Custom notifications. vim.notify is replaced, so every entry renders as its
-- own framed float in the statusline palette: a coloured icon, the level, the
-- module or client that raised it, and the wrapped message. A message that
-- arrives while its card is still up is counted on that card, not stacked. LSP
-- progress uses the same floats with a spinner and a done mark, which replaces
-- fidget. The history lives in :Notifications because the provider no longer
-- writes to :messages.

local levels = vim.log.levels
local card = require("ui.notify.card")
local history = require("ui.notify.history")
local progress = require("ui.notify.progress")

local M = {}

local MARGIN = card.MARGIN
local NS = card.NS
local LEVELS = card.LEVELS
local MAX_VISIBLE = 4

local active = {}
local next_id = 0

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

--- Point the frame at the level colour, so the border matches the icon and the
--- label. Runs on every refresh, because a progress card changes style when it
--- finishes.
--- @param item table
local function apply_border(item)
	if not (item.win and vim.api.nvim_win_is_valid(item.win)) then
		return
	end
	local group = item.style and item.style.group or card.level_info(item.level).group
	vim.wo[item.win].winhighlight = ("Normal:NormalFloat,FloatBorder:%s"):format(group)
end

--- Push the rendered lines and marks into the item's buffer.
--- @param item table
local function draw(item)
	if not (item.buf and vim.api.nvim_buf_is_valid(item.buf)) then
		return
	end
	vim.api.nvim_buf_set_lines(item.buf, 0, -1, false, item.lines)
	vim.api.nvim_buf_clear_namespace(item.buf, NS, 0, -1)
	card.apply_marks(item.buf, item.marks)
end

--- Re-render an item from its fields, then repaint it.
--- @param item table
local function refresh_item(item)
	item.lines, item.marks = card.render(item.source, item.level, item.message, item.width, item.style)
	item.height = #item.lines
	draw(item)
	apply_border(item)
	if item.win and vim.api.nvim_win_is_valid(item.win) and vim.api.nvim_win_get_height(item.win) ~= item.height then
		vim.api.nvim_win_set_config(item.win, { height = item.height })
	end
end

--- @param id integer
--- @param redraw boolean?
local function close_item(id, redraw)
	for index, item in ipairs(active) do
		if item.id == id then
			table.remove(active, index)
			card.stop_timer(item.timer)
			if item.win and vim.api.nvim_win_is_valid(item.win) then
				vim.api.nvim_win_close(item.win, true)
			end
			if item.buf and vim.api.nvim_buf_is_valid(item.buf) then
				vim.api.nvim_buf_delete(item.buf, { force = true })
			end
			if item.group then
				progress.release_group(item.group)
			end
			if redraw ~= false then
				position()
			end
			return
		end
	end
end

--- (Re)start the timeout that closes an item. A false or zero timeout leaves
--- the card up until it is pushed out.
--- @param item table
local function arm_timer(item)
	card.stop_timer(item.timer)
	item.timer = nil
	if not item.timeout then
		return
	end
	item.timer = vim.defer_fn(function()
		close_item(item.id)
	end, item.timeout)
end

--- Drop the oldest notification first, so progress cards are not pushed out by
--- ordinary messages that arrive in the same burst.
local function drop_one()
	for _, item in ipairs(active) do
		if not item.group then
			close_item(item.id, false)
			return
		end
	end
	close_item(active[1].id, false)
end

local function fit()
	local max_height = bottom_row()
	while #active > 1 and (#active > MAX_VISIBLE or total_height() > max_height) do
		drop_one()
	end
end

--- @param item table
local function open_item(item)
	item.buf = vim.api.nvim_create_buf(false, true)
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
	vim.wo[item.win].winblend = 0
	vim.wo[item.win].wrap = false
	vim.wo[item.win].cursorline = false
	draw(item)
	apply_border(item)
end

--- @param source string
--- @param level integer
--- @param message string
--- @param style table?
--- @param opts table?
--- @return table
local function add_item(source, level, message, style, opts)
	opts = opts or {}
	local width = card.card_width()
	local lines, marks = card.render(source, level, message, width, style)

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
		count = 1,
		group = opts.group,
	}
	open_item(item)
	table.insert(active, item)

	if not opts.group then
		-- Longer messages need longer on screen, so the extra lines add to the
		-- level's base time. opts.timeout overrides it, and false keeps the card.
		local timeout = opts.timeout
		if timeout == nil then
			timeout = math.min(card.level_info(level).timeout + math.max(0, #lines - 3) * 250, 15000)
		end
		item.timeout = type(timeout) == "number" and timeout > 0 and timeout or nil
		arm_timer(item)
	end

	fit()
	position()
	return item
end

--- Re-wrap every card for the new editor size, then re-stack them.
local function refit()
	if vim.o.columns < 20 or vim.o.lines < 8 then
		while #active > 0 do
			close_item(active[#active].id, false)
		end
		position()
		return
	end
	local width = card.card_width()
	for _, item in ipairs(active) do
		if item.width ~= width then
			item.width = width
			refresh_item(item)
		end
	end
	fit()
	position()
end

--- @param source string
--- @param level integer
--- @param message string
--- @param style table?
--- @param opts table?
local function show(source, level, message, style, opts)
	if vim.o.columns < 20 or vim.o.lines < 8 then
		return
	end

	add_item(source, level, message, style, opts)
end

--- Fold a repeated message into the newest card: count the repeats and restart
--- its timer, so a burst of the same message does not push the stack around.
--- @param source string
--- @param level integer
--- @param message string
--- @param style table?
--- @return boolean
local function repeat_newest(source, level, message, style)
	local item = active[#active]
	if not item or item.group or item.source ~= source or item.level ~= level or item.message ~= message then
		return false
	end
	local mine, theirs = item.style or {}, style or {}
	if mine.icon ~= theirs.icon or mine.label ~= theirs.label or mine.group ~= theirs.group then
		return false
	end
	item.count = item.count + 1
	mine.count = item.count
	item.style = mine
	refresh_item(item)
	arm_timer(item)
	return true
end

progress.configure({
	add = add_item,
	refresh = refresh_item,
	position = position,
	close = close_item,
})

--- Replace the default provider.
--- @param message string|string[]
--- @param level integer?
--- @param opts table? title, icon, label, group, timeout, hide_from_history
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
	source = vim.trim((source:gsub("%s+", " ")))

	if type(message) == "table" then
		message = table.concat(message, "\n")
	end
	-- Trailing whitespace would otherwise add blank lines to the card.
	message = tostring(message):gsub("^%s+", ""):gsub("%s+$", "")

	local style
	if opts.icon or opts.label or opts.group then
		style = { icon = opts.icon, label = opts.label, group = opts.group }
	end

	local function place()
		if repeat_newest(source, level, message, style) then
			return
		end
		if not opts.hide_from_history then
			history.record({
				source = source,
				level = level,
				message = message,
				time = os.time(),
				icon = style and style.icon,
				label = style and style.label,
				group = style and style.group,
			})
		end
		show(source, level, message, style, { timeout = opts.timeout })
	end

	-- Window APIs are not allowed in fast events, and LSP handlers notify from
	-- them.
	if vim.in_fast_event() then
		vim.schedule(place)
	else
		place()
	end
end

vim.notify = M.notify

M.open_history = history.open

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
			progress.handle(args)
		end)
	end,
})

vim.api.nvim_create_autocmd("LspDetach", {
	group = "UserNotify",
	callback = function(args)
		progress.detach(args.data.client_id)
	end,
})

vim.api.nvim_create_user_command("Notifications", M.open_history, { desc = "Show notification history" })

return M
