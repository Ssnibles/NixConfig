-- Keymaps and buffer features for attached LSP clients.
local lsp = vim.lsp
local goto_preview = require("goto-preview")
-- Switching between a source file and its header or spec.
local switch_targets = {
	c = { "h", "hpp" },
	cpp = { "hpp", "h" },
	cc = { "h", "hpp" },
	h = { "c", "cpp", "cc" },
	hpp = { "cpp", "c" },
	ts = { "spec.ts", "test.ts" },
	js = { "spec.js", "test.js" },
}
-- `foo.spec.ts` pairs with `foo.ts` as well as with the other test file, so a
-- test suffix comes off the stem before the candidates are built.
--- @param file string
--- @return string[]
local function sibling_paths(file)
	local extension = vim.fn.fnamemodify(file, ":e")
	local stem = vim.fn.fnamemodify(file, ":r")
	local base = stem:gsub("%.spec$", ""):gsub("%.test$", "")
	local paths = {}
	if base ~= stem then
		paths[1] = base .. "." .. extension
	end
	for _, suffix in ipairs(switch_targets[extension] or {}) do
		paths[#paths + 1] = base .. "." .. suffix
	end
	return paths
end
local function clangd_attached(bufnr)
	for _, client in ipairs(lsp.get_clients({ bufnr = bufnr })) do
		if client.name == "clangd" then
			return true
		end
	end
	return false
end

local function switch_source_header()
	-- clangd_extensions defines the command at startup, so check the client.
	if clangd_attached(0) then
		vim.cmd("ClangdSwitchSourceHeader")
		return
	end
	local file = vim.api.nvim_buf_get_name(0)
	if file == "" then
		return
	end
	for _, path in ipairs(sibling_paths(file)) do
		if path ~= file and vim.uv.fs_stat(path) then
			vim.cmd.edit({ args = { path } })
			return
		end
	end
	vim.notify("No matching source or header file", vim.log.levels.WARN)
end
local function show_hover_doc()
	lsp.buf.hover({
		max_width = math.floor(vim.o.columns * 0.6),
		max_height = math.floor(vim.o.lines * 0.4),
	})
end
local function attach_keymaps(bufnr, client)
	local function map(keys, rhs, desc)
		vim.keymap.set("n", keys, rhs, { buf = bufnr, desc = desc })
	end
	-- Navigation
	map("gd", lsp.buf.definition, "Go to definition")
	map("gD", lsp.buf.declaration, "Go to declaration")
	map("gi", lsp.buf.implementation, "Go to implementation")
	map("grr", function()
		require("fzf-lua").lsp_references({ jump_to_single_result = true })
	end, "Find references")
	map("K", show_hover_doc, "Hover documentation")
	map("L", lsp.buf.signature_help, "Signature help")
	-- Peek
	map("gpd", goto_preview.goto_preview_definition, "Peek definition")
	map("gpD", goto_preview.goto_preview_declaration, "Peek declaration")
	map("gpi", goto_preview.goto_preview_implementation, "Peek implementation")
	map("gpr", goto_preview.goto_preview_references, "Peek references")
	map("gpt", goto_preview.goto_preview_type_definition, "Peek type definition")
	map("<leader>cp", goto_preview.close_all_win, "Close previews")
	-- Refactoring
	vim.keymap.set("n", "<leader>rn", function()
		return ":IncRename " .. vim.fn.expand("<cword>")
	end, { buf = bufnr, desc = "Rename symbol", expr = true })
	map("<leader>ca", lsp.buf.code_action, "Code action")
	map("<leader>cl", function()
		pcall(lsp.codelens.run)
	end, "CodeLens action")
	-- Code outline and header switching. Only pair-aware buffers get the header
	-- key; every other language has no source/header counterpart.
	map("<leader>co", "<cmd>AerialToggle!<CR>", "Code outline")
	local extension = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":e")
	if switch_targets[extension] or (client and client.name == "clangd") then
		map("<leader>ch", switch_source_header, "Switch source/header")
	end
end
vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true }),
	callback = function(ev)
		local client = lsp.get_client_by_id(ev.data.client_id)
		attach_keymaps(ev.buf, client)
		if not client then
			return
		end
		if client:supports_method("textDocument/inlayHint", ev.buf) then
			pcall(lsp.inlay_hint.enable, true, { bufnr = ev.buf })
		end
		if client:supports_method("textDocument/codeLens", ev.buf) then
			pcall(lsp.codelens.enable, true, { bufnr = ev.buf })
		end
		if client:supports_method("textDocument/documentSymbol", ev.buf) then
			local navic = require("nvim-navic")
			if not navic.is_available(ev.buf) then
				pcall(navic.attach, client, ev.buf)
			end
		end
	end,
})

-- Highlight references to the symbol under the cursor while it rests.
vim.api.nvim_create_autocmd("CursorHold", {
	group = vim.api.nvim_create_augroup("UserLspDocumentHighlight", { clear = true }),
	callback = function()
		if vim.bo.buftype == "" and #lsp.get_clients({ bufnr = 0 }) > 0 then
			lsp.buf.document_highlight()
		end
	end,
})

vim.api.nvim_create_autocmd({ "CursorMoved", "InsertLeave" }, {
	group = "UserLspDocumentHighlight",
	callback = function()
		lsp.buf.clear_references()
	end,
})
