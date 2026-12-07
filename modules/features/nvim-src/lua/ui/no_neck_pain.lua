-- no-neck-pain: an empty pad on each side, so the focused window and its code
-- stay in the middle of the screen. Off by default; <leader>wc toggles it.
require("no-neck-pain").setup({
	-- Columns of code. The pads are only created when the screen is at least
	-- 20 columns wider than this.
	width = 100,
	-- Plugin mappings have no descriptions, which breaks the keymaps picker and
	-- mini.clue conventions.
	mappings = { enabled = false },
	buffers = {
		wo = {
			signcolumn = "no",
			foldcolumn = "0",
			statuscolumn = "",
		},
	},
	integrations = {
		aerial = { position = "right" },
		oil = { position = "none" },
		["neo-tree"] = { position = "left" },
		["dap-view"] = { position = "right" },
	},
})
