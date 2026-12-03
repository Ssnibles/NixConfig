-- Rust keys. Both commands are buffer-local: the ftplugin creates
-- :RustAnalyzer for every Rust buffer, and :RustLsp appears once the client
-- initialises. Each key goes through a guard. The setup is in lang/rust.lua.
local map = vim.keymap.set

local function buffer_command(name, ...)
	if vim.fn.exists(":" .. name) ~= 2 then
		vim.notify((":%s is only available in a Rust buffer with a running client"):format(name), vim.log.levels.WARN)
		return
	end
	vim.cmd[name](...)
end

local function rustlsp(...)
	buffer_command("RustLsp", ...)
end

local function command(keys, arguments, desc)
	map("n", keys, function()
		rustlsp(arguments)
	end, { desc = desc })
end

command("<leader>rr", "runnables", "Rust runnables")
command("<leader>rt", { "testables", { background = true } }, "Rust testables")
command("<leader>rm", "expandMacro", "Rust expand macro")
command("<leader>ro", "openDocs", "Rust open docs")
command("<leader>rp", "parentModule", "Rust parent module")
command("<leader>rH", "reloadWorkspace", "Rust reload workspace")
command("<leader>re", "rebuildMacros", "Rust rebuild macros")
map({ "n", "v" }, "<leader>ra", function()
	rustlsp("codeAction")
end, { desc = "Rust code action" })
map("n", "<leader>rs", function()
	buffer_command("RustAnalyzer", "restart")
end, { desc = "Rust restart server" })
