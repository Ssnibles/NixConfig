local uitext = require("ui.text")

local M = {}

--- Escape literal data for a statusline string.
--- @param text any
--- @return string
function M.escape(text)
	return (tostring(text):gsub("%%", "%%%%"))
end

--- Display width of a formatted segment, ignoring highlight transitions and
--- statusline items such as %<, %= and %S.
--- @param text string
--- @return integer
function M.width(text)
	local plain = text:gsub("%%#.-#", ""):gsub("%%%%", "%%"):gsub("%%.", "")
	return uitext.strwidth(plain)
end

return M
