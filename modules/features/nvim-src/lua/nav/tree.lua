-- neo-tree: the project sidebar. Filesystem only; oil stays the buffer for file
-- operations and fzf-lua finds files.

local M = {}

-- neo-tree takes file icons through nvim-web-devicons when it is present.
-- ui/init.lua mocks that API with mini.icons, so the tree and the statusline
-- share one icon set.
require("neo-tree").setup({
	sources = { "filesystem" },
	close_if_last_window = true,
	sort_case_insensitive = true,
	enable_git_status = false,
	source_selector = { winbar = false, statusline = false },
	window = {
		position = "left",
		width = 32,
	},
	filesystem = {
		-- Dotfiles stay visible, matching oil's `show_hidden`. Gitignored paths
		-- are hidden until `H` is pressed in the tree.
		filtered_items = { hide_dotfiles = false, hide_gitignored = true },
		follow_current_file = { enabled = true },
		-- Keeps the tree in step with edits made outside Neovim, such as a
		-- jjui or tmux session.
		use_libuv_file_watcher = true,
	},
})

--- Show the tree with the current file revealed, or close it when it is open.
function M.toggle()
	require("neo-tree.command").execute({
		action = "focus",
		source = "filesystem",
		reveal = true,
		toggle = true,
	})
end

return M
