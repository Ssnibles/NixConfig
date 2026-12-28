-- Start screen shown when Neovim opens with no file or arguments.

local starter = require("mini.starter")

starter.setup({
	evaluate_single = true,
	header = "\nNeovim\n",
	footer = "\n<C-p> files   <leader>/ grep   <leader>e explorer   <leader>fk keymaps\n",
	items = {
		{
			{ name = "Find files", action = "FzfLua files", section = "Start" },
			{ name = "Live grep", action = "FzfLua live_grep", section = "Start" },
			{ name = "Recent files", action = "FzfLua oldfiles", section = "Start" },
			{ name = "Buffers", action = "FzfLua buffers", section = "Start" },
			{ name = "File explorer", action = "lua require('nav.tree').toggle()", section = "Start" },
			{ name = "New buffer", action = "enew", section = "Start" },
		},
		starter.sections.recent_files(6, false, false),
	},
	content_hooks = {
		starter.gen_hook.adding_bullet(),
		starter.gen_hook.aligning("center", "center"),
	},
})

vim.api.nvim_create_user_command("Starter", function()
	require("mini.starter").open()
end, { desc = "Open the start screen" })
