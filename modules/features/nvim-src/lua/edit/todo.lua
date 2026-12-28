-- TODO-style comment highlighting and navigation. One keyword list drives both
-- mini.hipatterns and the ]T/[T motions and the project picker.

local M = {}

local entries = {
	{ word = "FIXME", group = "MiniHipatternsFixme" },
	{ word = "TODO", group = "MiniHipatternsTodo" },
	{ word = "NOTE", group = "MiniHipatternsNote" },
	{ word = "HACK", group = "MiniHipatternsHack" },
}

M.highlighters = {}
local words = {}
for _, entry in ipairs(entries) do
	M.highlighters[entry.word:lower()] = {
		pattern = ("%%f[%%w]()%s()%%f[%%W]"):format(entry.word),
		group = entry.group,
	}
	words[#words + 1] = entry.word
end

M.vim_pattern = "\\<\\(" .. table.concat(words, "\\|") .. "\\)\\>"
M.rg_pattern = "\\b(" .. table.concat(words, "|") .. ")\\b"

--- @param direction "next"|"prev"
function M.jump(direction)
	local flags = direction == "next" and "W" or "bW"
	if vim.fn.search(M.vim_pattern, flags) == 0 then
		vim.notify("No TODO comment found", vim.log.levels.INFO)
	end
end

return M
