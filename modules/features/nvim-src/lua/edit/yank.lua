-- Yank history and put improvements.

require("yanky").setup({
	highlight = { timer = 150 },
	system_clipboard = { sync_with_ring = not vim.env.SSH_CONNECTION },
})
