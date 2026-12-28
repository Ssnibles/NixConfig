local library = { vim.env.VIMRUNTIME, vim.fn.stdpath("config") }
local seen = {}
for _, path in ipairs(library) do
	seen[path] = true
end
-- Nix puts plugins on the packpath, so add each plugin's Lua root to the
-- language server library as well as Neovim's own runtime.
for _, lua_dir in ipairs(vim.api.nvim_get_runtime_file("lua", true)) do
	local root = vim.fs.dirname(lua_dir)
	if not seen[root] then
		seen[root] = true
		library[#library + 1] = root
	end
end

return {
	cmd = { "lua-language-server" },
	filetypes = { "lua" },
	root_markers = { ".luarc.json", ".stylua.toml", "flake.nix", ".git" },
	settings = {
		Lua = {
			hint = { enable = true, arrayIndex = "Disable" },
			runtime = { version = "LuaJIT" },
			diagnostics = { globals = { "vim" } },
			completion = {
				callSnippet = "Replace",
				keywordSnippet = "Replace",
				displayContext = 5,
			},
			workspace = {
				checkThirdParty = false,
				library = library,
			},
			telemetry = { enable = false },
		},
	},
}
