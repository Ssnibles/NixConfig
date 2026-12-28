-- Small user commands.

-- Single quotes: a double quote starts a comment in the Ex command line.
vim.api.nvim_create_user_command("Mes", "new | put =execute('messages')", {})

vim.api.nvim_create_user_command("StartupTime", function()
	local path = vim.fs.joinpath(vim.fn.stdpath("cache"), "startuptime.log")
	-- progpath is the unwrapped binary; the wrapper on PATH carries the plugins.
	local exe = vim.fn.exepath("nvim")
	if exe == "" then
		exe = vim.v.progpath
	end
	local result = vim
		.system({
			exe,
			"--headless",
			"--startuptime",
			path,
			"+qa",
		}, { env = { NVIM_STARTUP_TIME = "1" } })
		:wait()
	if result.code ~= 0 then
		vim.notify("Startup profiling failed: " .. (result.stderr or "unknown error"), vim.log.levels.ERROR)
		return
	end
	vim.cmd.edit({ args = { path } })
end, { desc = "Profile Neovim startup time" })
