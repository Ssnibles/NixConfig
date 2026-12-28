-- Keep the working directory at the current file's project root so pickers,
-- grep, jjui and test runners share one project context.

local markers = {
	".git",
	"flake.nix",
	"package.json",
	"Cargo.toml",
	"project.godot",
	"go.mod",
	"pyproject.toml",
	"pom.xml",
	"build.gradle",
	"build.gradle.kts",
	"CMakeLists.txt",
	"Makefile",
}

local M = {}

local function root_for(buf)
	if vim.bo[buf].buftype ~= "" then
		return nil
	end
	local name = vim.api.nvim_buf_get_name(buf)
	if name == "" then
		return nil
	end
	return vim.fs.root(name, markers)
end

local function change(buf)
	local root = root_for(buf)
	if not root then
		return
	end
	local cwd = vim.uv.fs_realpath(vim.fn.getcwd()) or vim.fn.getcwd()
	if cwd == (vim.uv.fs_realpath(root) or root) then
		return
	end
	vim.api.nvim_set_current_dir(root)
end

vim.api.nvim_create_autocmd({ "BufEnter", "VimEnter" }, {
	group = vim.api.nvim_create_augroup("UserProjectRoot", { clear = true }),
	callback = function()
		change(vim.api.nvim_get_current_buf())
	end,
})

--- Change to the current buffer's project root on demand.
function M.chdir()
	local root = root_for(vim.api.nvim_get_current_buf())
	if root then
		vim.api.nvim_set_current_dir(root)
	end
end

vim.api.nvim_create_user_command("ProjectRoot", M.chdir, { desc = "Change to the project root" })

return M
