-- HTTP request files with kulala.nvim. Filetypes are registered in filetypes.lua.

require("kulala").setup({})

local function map(buf, keys, rhs, desc)
	vim.keymap.set("n", keys, rhs, { buf = buf, desc = desc })
end

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("UserHttp", { clear = true }),
	pattern = "http",
	callback = function(ev)
		local kulala = require("kulala")
		map(ev.buf, "<leader>Rs", kulala.run, "Send request")
		map(ev.buf, "<leader>Ra", kulala.run_all, "Send all requests")
		map(ev.buf, "<leader>Rr", kulala.replay, "Replay last request")
		map(ev.buf, "<leader>Rt", kulala.toggle_view, "Toggle headers/body")
		map(ev.buf, "<leader>Rc", kulala.copy, "Copy as cURL")
		map(ev.buf, "<leader>Rq", kulala.close, "Close response window")
	end,
})
