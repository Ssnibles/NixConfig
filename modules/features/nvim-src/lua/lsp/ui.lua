-- LSP UI: the code outline (aerial), peek windows (goto-preview) and
-- breadcrumbs for the statusline (nvim-navic).

require("aerial").setup({
	on_attach = function(bufnr)
		vim.keymap.set("n", "[a", "<cmd>AerialPrev<CR>", { buf = bufnr, desc = "Previous symbol (Aerial)" })
		vim.keymap.set("n", "]a", "<cmd>AerialNext<CR>", { buf = bufnr, desc = "Next symbol (Aerial)" })
	end,
	show_guides = true,
	layout = { max_width = { 40, 0.2 }, min_width = 30, default_direction = "prefer_right" },
	filter_kind = false,
	highlight_on_hover = true,
	autojump = false,
})

require("goto-preview").setup({
	references = { provider = "fzf_lua" },
})

require("nvim-navic").setup({
	highlight = false,
	separator = " > ",
	depth_limit = 5,
	depth_limit_indicator = "…",
	lazy_update_context = true,
})
