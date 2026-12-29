-- LSP wiring: shared capabilities, server registration and :LspHealth. Server
-- definitions live one per file in lsp/, which `vim.lsp.config` resolves by
-- name. Attach keymaps and the LSP UI plugins are separate files.

local lsp = vim.lsp
local util = require("util")

-- Servers are the lsp/<name>.lua files in the config directory. Deriving the
-- list from the files means adding a server needs no second edit here. A
-- server is only enabled when its executable exists, or when its command is a
-- function that decides where to connect, so optional servers stay quiet.
local servers = {}
do
	local dir = vim.fs.joinpath(vim.fn.stdpath("config"), "lsp")
	local ok, entries = pcall(function()
		local found = {}
		for name, kind in vim.fs.dir(dir) do
			if kind == "file" and name:match("%.lua$") then
				found[#found + 1] = (name:gsub("%.lua$", ""))
			end
		end
		return found
	end)
	if ok and type(entries) == "table" then
		servers = entries
	end
end
table.sort(servers)

-- Servers are available when their executable exists, or when they define a
-- command function that decides where to connect.
local function server_available(name)
	local cmd = vim.tbl_get(lsp.config[name] or {}, "cmd")
	if type(cmd) == "function" then
		return true, nil
	end
	local exe = type(cmd) == "table" and cmd[1] or nil
	if type(exe) == "string" and vim.fn.executable(exe) == 1 then
		return true, vim.fn.exepath(exe)
	end
	return false, type(exe) == "string" and exe or name
end

require("lsp.attach")
require("lsp.ui")

lsp.config("*", { capabilities = util.lsp_capabilities() })

for _, name in ipairs(servers) do
	if server_available(name) then
		lsp.enable(name)
	end
end

local function health_lines()
	local lines = {}
	for _, name in ipairs(servers) do
		local available, detail = server_available(name)
		if available then
			lines[#lines + 1] = detail and ("- %s: OK (%s)"):format(name, detail) or ("- %s: OK"):format(name)
		else
			lines[#lines + 1] = ("- %s: missing `%s`"):format(name, detail)
		end
	end
	local active = lsp.get_clients({ bufnr = 0 })
	if #active == 0 then
		lines[#lines + 1] = "Active: none"
	else
		local names = {}
		for _, client in ipairs(active) do
			names[#names + 1] = client.name
		end
		lines[#lines + 1] = "Active: " .. table.concat(names, ", ")
	end
	return lines
end

local function fit_height(lines)
	return math.max(3, math.min(#lines + 2, vim.o.lines - 3))
end

local function show_health(lines)
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		if vim.api.nvim_win_is_valid(win) then
			local buf = vim.api.nvim_win_get_buf(win)
			if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == "lsp-health" then
				vim.api.nvim_set_current_win(win)
				vim.bo[buf].modifiable = true
				vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
				pcall(vim.api.nvim_win_set_height, win, fit_height(lines))
				vim.bo[buf].modifiable = false
				return
			end
		end
	end
	vim.cmd("botright new")
	local buf = vim.api.nvim_get_current_buf()
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	pcall(vim.api.nvim_win_set_height, 0, fit_height(lines))
	vim.bo[buf].buftype = "nofile"
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].filetype = "lsp-health"
	vim.bo[buf].modifiable = false
end

vim.api.nvim_create_user_command("LspHealth", function()
	show_health(health_lines())
end, { desc = "Show LSP health details" })
