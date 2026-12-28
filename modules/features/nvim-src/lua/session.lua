-- Sessions via mini.sessions. A session is restored on startup only when
-- Neovim opens with no file, and the active session is written before leaving.

local sessions = require("mini.sessions")

local M = {}

sessions.setup({
	autoread = vim.env.NVIM_STARTUP_TIME == nil,
	autowrite = true,
})

--- Prompt for a name and save the current layout as a session.
function M.write()
	vim.ui.input({
		prompt = "Session name: ",
		default = vim.fn.fnamemodify(vim.fn.getcwd(), ":t"),
	}, function(name)
		if not name or name == "" then
			return
		end
		sessions.write(name, { force = true })
	end)
end

return M
