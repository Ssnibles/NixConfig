-- Godot projects: expose a Neovim server in the project root so the Godot
-- editor can open GDScript and shaders here, and retry the GDScript LSP when
-- the Godot editor starts after Neovim.

local group = vim.api.nvim_create_augroup("UserGodot", { clear = true })
local started = {}

local function ensure_server(buf)
	if vim.bo[buf].buftype ~= "" then
		return
	end
	local name = vim.api.nvim_buf_get_name(buf)
	if name == "" then
		return
	end
	local root = vim.fs.root(name, { "project.godot" })
	if not root or started[root] then
		return
	end
	local path = vim.fs.joinpath(root, "server.pipe")
	if vim.uv.fs_stat(path) then
		started[root] = true
		return
	end
	if pcall(vim.fn.serverstart, path) then
		started[root] = true
	end
end

vim.api.nvim_create_autocmd({ "BufEnter", "VimEnter" }, {
	group = group,
	callback = function()
		ensure_server(vim.api.nvim_get_current_buf())
	end,
})

-- If Godot starts after the .gd file was opened, the first attach probe found
-- no listener. Retry when the user returns to Neovim.
vim.api.nvim_create_autocmd("FocusGained", {
	group = group,
	callback = function()
		for _, buf in ipairs(vim.api.nvim_list_bufs()) do
			if vim.bo[buf].filetype == "gdscript" then
				vim.lsp.enable("gdscript")
				return
			end
		end
	end,
})
