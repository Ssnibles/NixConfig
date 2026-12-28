-- REST client scratchpad. Request keys are buffer-local in lang/http.lua.
local map = vim.keymap.set

map("n", "<leader>Rb", function()
	require("kulala").scratchpad()
end, { desc = "Open REST scratchpad" })
