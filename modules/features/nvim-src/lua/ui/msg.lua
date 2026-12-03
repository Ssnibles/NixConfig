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

-- ui2 has no hook for routing a message, so intercept msg_show and classify
-- every kind it can emit (:h ui-messages). Kinds that read as a notification
-- go to the toast stack; the rest keep their ui2 window, because they are
-- interactive or need more room than a toast. A kind that is not listed here is
-- unknown, so it falls through like the empty kind, which is what the API asks
-- clients to do. The :messages history is untouched either way. Re-check the
-- list on Neovim upgrades.
local levels = vim.log.levels
local notifications = {
	-- Errors and warnings: the ones worth keeping on screen.
	emsg = { level = levels.ERROR },
	echoerr = { level = levels.ERROR },
	lua_error = { level = levels.ERROR },
	rpc_error = { level = levels.ERROR },
	wmsg = { level = levels.WARN },
	shell_err = { level = levels.WARN },
	-- Ordinary output and status.
	echo = { level = levels.INFO },
	echomsg = { level = levels.INFO },
	lua_print = { level = levels.INFO },
	verbose = { level = levels.INFO },
	undo = { level = levels.INFO },
	quickfix = { level = levels.INFO },
	shell_ret = { level = levels.INFO },
	bufwrite = { level = levels.INFO, label = "SAVE", icon = "󰆓", group = "MsgSave" },
}
-- Kept in the ui2 windows: ""/empty clears the cmdline, confirm precedes a
-- prompt, wildlist and completion are menu state, list_cmd is paged :ls/:set
-- output, search_cmd is the pattern being typed and search_count is drawn in
-- the cmdline, shell_cmd/shell_out are the paged :!cmd block, and progress is
-- replaced in place while a buffer is read or written.

local messages = require("vim._core.ui2.messages")
local msg_show = messages.msg_show
-- Without the original function the wrapper would drop everything it does not
-- handle, so leave the provider alone instead.
if type(msg_show) ~= "function" then
	return
end
messages.msg_show = function(kind, content, replace_last, history, append, id, trigger)
	local route = notifications[kind]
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
