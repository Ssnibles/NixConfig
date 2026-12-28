-- Linting (nvim-lint): Nix and C/C++ linters, run on read and save.

local lint = require("lint")

local M = {}

-- nvim-lint's deadnix parser leaves out the source label that inline
-- diagnostics show, so add it back.
local deadnix = lint.linters.deadnix
local parse_deadnix = deadnix.parser
deadnix.parser = function(...)
	local diagnostics = parse_deadnix(...)
	for _, diagnostic in ipairs(diagnostics) do
		diagnostic.source = "deadnix"
	end
	return diagnostics
end

local linters_by_ft = {
	nix = { "deadnix", "statix" },
	c = { "cppcheck" },
	cpp = { "cppcheck" },
	gdscript = { "gdlint" },
}
lint.linters_by_ft = linters_by_ft

--- Run the linters for the current buffer, if it has any.
function M.run()
	if not linters_by_ft[vim.bo.filetype] then
		return
	end
	-- The file linters read the file from disk, so an unnamed buffer has
	-- nothing to check.
	if vim.api.nvim_buf_get_name(0) == "" then
		return
	end
	lint.try_lint(nil, { ignore_errors = true })
end

--- Run the linters and report that it happened, for the manual key.
function M.run_and_notify()
	if not linters_by_ft[vim.bo.filetype] then
		vim.notify("No linters for " .. (vim.bo.filetype ~= "" and vim.bo.filetype or "this buffer"))
		return
	end
	M.run()
	vim.notify("Triggered linters for " .. vim.bo.filetype)
end

vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost" }, {
	group = vim.api.nvim_create_augroup("UserLint", { clear = true }),
	callback = M.run,
})

return M
