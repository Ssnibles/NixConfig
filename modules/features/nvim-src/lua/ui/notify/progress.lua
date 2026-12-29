-- LSP progress cards: one float per client with a spinner and running task list.

local card = require("ui.notify.card")
local levels = vim.log.levels

local M = {}

local SPINNER = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
local DONE_ICON = "󰄬"
local SPINNER_MS = 80
local DONE_TTL = 1500
local MAX_TASKS = 5

local groups = {}
local spinner = { frame = 0, timer = nil }
local api = {}

--- @param group table
--- @return boolean
local function group_running(group)
	return next(group.tasks) ~= nil
end

--- @param group table
--- @return integer|nil
local function group_percentage(group)
	local sum, count = 0, 0
	for _, task in pairs(group.tasks) do
		if task.percentage then
			sum = sum + task.percentage
			count = count + 1
		end
	end
	return count > 0 and math.floor(sum / count) or nil
end

--- @param group table
local function spinner_style(group)
	local percentage = group_percentage(group)
	return {
		icon = SPINNER[(spinner.frame % #SPINNER) + 1],
		label = percentage and ("LSP %d%%"):format(percentage) or "LSP",
		group = "NotifyInfo",
	}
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
			if task.percentage then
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
	item.style = group_running(group) and spinner_style(group) or done_style()
	api.refresh(item)
	api.position()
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
	card.stop_timer(spinner.timer)
	spinner.timer = nil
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
					group.item.style = spinner_style(group)
					api.refresh(group.item)
				end
			end
			if not any then
				stop_spinner()
			end
		end)
	)
end

--- @param client_id integer
local function close_group(client_id)
	local group = groups[client_id]
	if not group then
		return
	end
	groups[client_id] = nil
	card.stop_timer(group.timer)
	group.timer = nil
	if group.item then
		api.close(group.item.id)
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
		card.stop_timer(group.timer)
		group.timer = nil
		if not group.tasks[key] then
			group.order[#group.order + 1] = key
		end
		group.tasks[key] = {
			title = value.title,
			message = value.message,
			percentage = value.percentage,
		}
		if not group.item or not vim.api.nvim_win_is_valid(group.item.win) then
			group.item = api.add(source, levels.INFO, group_text(group), spinner_style(group), { group = group })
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
			api.refresh(group.item)
			api.position()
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

	local task = group.tasks[key]
	task.title = value.title or task.title
	task.message = value.message or task.message
	task.percentage = value.percentage or task.percentage
	refresh_group(group)
end

--- @param callbacks table
function M.configure(callbacks)
	api = callbacks
end

--- @param args table
function M.handle(args)
	on_progress(args)
end

--- @param group table
function M.release_group(group)
	if not group then
		return
	end
	if groups[group.client_id] == group then
		groups[group.client_id] = nil
	end
	card.stop_timer(group.timer)
	group.timer = nil
	group.item = nil
	if not running_progress() then
		stop_spinner()
	end
end

--- @param client_id integer
function M.detach(client_id)
	close_group(client_id)
end

return M
