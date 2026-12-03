-- Mini.nvim modules that need no per-plugin file.

require("mini.ai").setup({
	n_lines = 500,
	custom_textobjects = {
		B = function()
			return {
				from = { line = 1, col = 1 },
				to = { line = vim.fn.line("$"), col = math.max(vim.fn.getline("$"):len(), 1) },
			}
		end,
	},
})

-- Surround keys are one list. mini.surround and mini.clue both read it, so the
-- menu cannot drift from the mappings.
local surrounds = {
	{ action = "add", keys = "sa", desc = "Add surrounding" },
	{ action = "delete", keys = "sd", desc = "Delete surrounding" },
	{ action = "replace", keys = "sr", desc = "Replace surrounding" },
	{ action = "find", keys = "sf", desc = "Find surrounding" },
	{ action = "find_left", keys = "sF", desc = "Find surrounding left", normal_only = true },
	{ action = "highlight", keys = "sh", desc = "Highlight surrounding" },
	{ action = "update_n_lines", keys = "sn", desc = "Update n lines", normal_only = true },
}
local surround_mappings = {}
local surround_clues = { { mode = { "n", "x" }, keys = "s", desc = "+surround" } }
for _, surround in ipairs(surrounds) do
	surround_mappings[surround.action] = surround.keys
	local mode = surround.normal_only and "n" or { "n", "x" }
	surround_clues[#surround_clues + 1] = { mode = mode, keys = surround.keys, desc = surround.desc }
end

require("mini.surround").setup({ mappings = surround_mappings })

-- mini.clue (which-key). Leader groups come from keymaps/groups.lua so the
-- menu and the actual mappings cannot drift apart.
local clue = require("mini.clue")
local clues = {
	clue.gen_clues.builtin_completion(),
	clue.gen_clues.g(),
	clue.gen_clues.marks(),
	clue.gen_clues.registers(),
	clue.gen_clues.windows(),
	clue.gen_clues.z(),
}
for _, group in ipairs(require("keymaps.groups")) do
	clues[#clues + 1] = { mode = "n", keys = group.keys, desc = group.desc }
end
for _, entry in ipairs(surround_clues) do
	clues[#clues + 1] = entry
end
clue.setup({
	clues = clues,
	triggers = {
		{ mode = "n", keys = "<Leader>" },
		{ mode = "x", keys = "<Leader>" },
		{ mode = "n", keys = "g" },
		{ mode = "n", keys = "z" },
		{ mode = "n", keys = "<C-w>" },
		{ mode = "n", keys = "s" },
	},
	window = { delay = 300, config = { border = "rounded", width = "auto" } },
})

local hipatterns = require("mini.hipatterns")
hipatterns.setup({
	highlighters = {
		fixme = { pattern = "%f[%w]()FIXME()%f[%W]", group = "MiniHipatternsFixme" },
		todo = { pattern = "%f[%w]()TODO()%f[%W]", group = "MiniHipatternsTodo" },
		note = { pattern = "%f[%w]()NOTE()%f[%W]", group = "MiniHipatternsNote" },
		hack = { pattern = "%f[%w]()HACK()%f[%W]", group = "MiniHipatternsHack" },
		hex_color = hipatterns.gen_highlighter.hex_color(),
	},
})

require("mini.cursorword").setup({ delay = 200 })
require("mini.align").setup()
require("mini.move").setup()
require("mini.operators").setup({ replace = { prefix = "gR" } })
require("mini.splitjoin").setup()
require("mini.trailspace").setup()
require("mini.pairs").setup()
require("mini.bufremove").setup()

-- Empty suffixes disable the targets that already have bespoke mappings:
-- treesitter function/class jumps, diagnostics with floats, and the rest.
require("mini.bracketed").setup({
	buffer = { suffix = "" },
	comment = { suffix = "" },
	diagnostic = { suffix = "" },
	file = { suffix = "" },
	location = { suffix = "" },
	quickfix = { suffix = "" },
	treesitter = { suffix = "" },
})
