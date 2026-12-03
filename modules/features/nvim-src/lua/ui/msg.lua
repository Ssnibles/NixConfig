-- Message windows. ui2 frames the message window itself, but with 'cmdheight'
-- at 0 it leaves the pager and dialog without an edge, and those fill the screen
-- so only a top rule can be drawn.

local function rule()
	local sep = vim.opt.fillchars:get().msgsep or "─"
	return { "", { sep, "MsgSeparator" }, "", "", "", "", "", "" }
end

local function style(win)
	vim.wo[win].winblend = 0
	if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "msg" then
		vim.api.nvim_win_set_config(win, { border = "rounded" })
	else
		vim.api.nvim_win_set_config(win, { border = rule() })
	end
end

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("UserMsg", { clear = true }),
	pattern = { "msg", "dialog", "pager" },
	callback = function(ev)
		local win = vim.api.nvim_get_current_win()
		if vim.api.nvim_win_get_buf(win) == ev.buf then
			style(win)
		end
	end,
})

-- Style windows that ui2 created before this file loaded.
for _, win in ipairs(vim.api.nvim_list_wins()) do
	local ft = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
	if ft == "msg" or ft == "dialog" or ft == "pager" then
		style(win)
	end
end

-- ui2 has no hook for routing a message, so intercept msg_show. The kinds that
-- read as notifications go to the toast stack, which keeps every notification
-- in the top-right corner. Command output, prompts, the pager and dialogs stay
-- in the ui2 windows, and the :messages history is untouched. Re-check on
-- Neovim upgrades.
local routes = {
	bufwrite = { level = vim.log.levels.INFO, label = "SAVE", icon = "󰆓", group = "MsgSave" },
	emsg = { level = vim.log.levels.ERROR },
	echoerr = { level = vim.log.levels.ERROR },
	lua_error = { level = vim.log.levels.ERROR },
	rpc_error = { level = vim.log.levels.ERROR },
	wmsg = { level = vim.log.levels.WARN },
	echo = { level = vim.log.levels.INFO },
	echomsg = { level = vim.log.levels.INFO },
	lua_print = { level = vim.log.levels.INFO },
}

local messages = require("vim._core.ui2.messages")
local msg_show = messages.msg_show
messages.msg_show = function(kind, content, replace_last, history, append, id, trigger)
	local route = routes[kind]
	if not route or append or not content or not content[1] then
		return msg_show(kind, content, replace_last, history, append, id, trigger)
	end

	local parts = {}
	for _, chunk in ipairs(content) do
		parts[#parts + 1] = chunk[2] or ""
	end
	local text = table.concat(parts)
	if text:match("^%s*$") then
		return msg_show(kind, content, replace_last, history, append, id, trigger)
	end

	-- The core emits a filename-only bufwrite first, then the line/byte report.
	if kind == "bufwrite" and not text:match("%d+ line") then
		return
	end

	require("ui.notify").notify(text, route.level, {
		title = false,
		icon = route.icon,
		label = route.label,
		group = route.group,
	})
end
