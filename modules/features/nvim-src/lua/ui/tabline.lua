-- Buffer tabs for open listed buffers. mini.icons provides the file icons.

local tabline = require("mini.tabline")

tabline.setup({
	show_icons = true,
	format = function(buf_id, label)
		if vim.bo[buf_id].buftype == "terminal" then
			label = "terminal"
		end
		local text = tabline.default_format(buf_id, label)
		if vim.bo[buf_id].modified then
			text = text:gsub("%s+$", "") .. " ● "
		end
		return text
	end,
})
