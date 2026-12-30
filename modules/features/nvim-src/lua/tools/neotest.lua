-- Neotest adapters for the supported language toolchains. Setup runs after
-- project.lua has selected the working directory, because neotest-java reads
-- cwd when the adapter is created.

local M = {}

local function junit_jar_path()
	local configured = vim.env.NVIM_JUNIT_JAR
	if configured and configured ~= "" then
		return configured
	end
	local pattern = vim.fs.joinpath(vim.fn.stdpath("data"), "neotest-java", "junit-platform-console-standalone-*.jar")
	return vim.fn.glob(pattern, false, true)[1]
end

local junit_jar = junit_jar_path()

function M.setup()
	-- The Nix store path has a version suffix, so neotest-plenary's suffix
	-- check misses its own run_tests.lua. Match the plugin name instead.
	local plenary_base = require("neotest-plenary.base")
	local get_script_path = plenary_base.get_script_path
	plenary_base.get_script_path = function()
		local path = get_script_path()
		if path then
			return path
		end
		for _, candidate in ipairs(vim.api.nvim_get_runtime_file("run_tests.lua", true)) do
			if candidate:find("neotest%-plenary") then
				return candidate
			end
		end
	end

	require("neotest").setup({
		adapters = {
			require("neotest-python")({ runner = "pytest" }),
			require("neotest-golang")({}),
			require("neotest-rust")({ dap_adapter = "lldb" }),
			require("neotest-java")({
				junit_jar = junit_jar,
				disable_update_notifications = true,
			}),
			require("neotest-plenary"),
		},
		status = { virtual_text = true },
		output = { open_on_run = true },
		quickfix = {
			open = function()
				vim.cmd("copen")
			end,
		},
	})
end

vim.api.nvim_create_autocmd("VimEnter", {
	group = vim.api.nvim_create_augroup("UserNeotest", { clear = true }),
	once = true,
	callback = M.setup,
})

return M
