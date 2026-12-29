-- Shared text measurement and wrapping for custom UI components.

local M = {}

local strwidth = vim.api.nvim_strwidth

M.strwidth = strwidth

--- Width in cells, using the renderer's rules for tabs and wide glyphs.
--- Unmeasurable input (for example NUL bytes) falls back to byte length.
--- @param value string
--- @return integer
function M.width(value)
	local ok, width = pcall(vim.fn.strdisplaywidth, value)
	return ok and width or #value
end

--- Longest prefix of `word` that fits in `width` cells, as a character count.
--- @param word string
--- @param width integer
--- @return integer
function M.fit_chars(word, width)
	local chars = vim.fn.strchars(word)
	while chars > 0 and strwidth(vim.fn.strcharpart(word, 0, chars)) > width do
		chars = chars - 1
	end
	return chars
end

--- Keep the start of `value` within `width` cells, marking the cut.
--- Counts cells and characters separately, so wide glyphs and multibyte text
--- are never split.
--- @param value string
--- @param width integer
--- @return string
function M.truncate(value, width)
	if strwidth(value) <= width then
		return value
	end
	local chars = M.fit_chars(value, math.max(width - 1, 0))
	return vim.fn.strcharpart(value, 0, chars) .. "…"
end

--- Pad `value` to `width` cells.
--- @param value string
--- @param width integer
--- @return string
function M.pad(value, width)
	return value .. string.rep(" ", math.max(0, width - M.width(value)))
end

--- Wrap to `width` cells at spaces; break words that are wider than a line.
--- @param value string
--- @param width integer
--- @return string[]
function M.wrap(value, width)
	local lines = {}
	for _, paragraph in ipairs(vim.split(value, "\n", { plain = true })) do
		local line = ""
		for _, word in ipairs(vim.split(paragraph, "%s+", { trimempty = true })) do
			local candidate = line == "" and word or (line .. " " .. word)
			if strwidth(candidate) <= width then
				line = candidate
			else
				if line ~= "" then
					lines[#lines + 1] = line
					line = ""
				end
				while strwidth(word) > width do
					local chars = M.fit_chars(word, width)
					if chars == 0 then
						break
					end
					lines[#lines + 1] = vim.fn.strcharpart(word, 0, chars)
					word = vim.fn.strcharpart(word, chars)
				end
				line = word
			end
		end
		lines[#lines + 1] = line
	end
	return lines
end

local function preserved_lines(value)
	value = value:gsub("\r\n", "\n"):gsub("\r", "\n")
	local lines = {}
	for _, line in ipairs(vim.split(value, "\n", { plain = true })) do
		if line ~= "" then
			lines[#lines + 1] = line
		end
	end
	return lines
end

local function wrap_preserved_line(line, width)
	if line:match("^%s*$") then
		return { line }
	end
	local lines = {}
	local prefix = line:match("^%s*")
	local start_idx = 1
	local last_e = line:find("%S+")
	local pos = last_e + 1

	local function emit()
		if start_idx == 1 then
			lines[#lines + 1] = line:sub(1, last_e)
		else
			lines[#lines + 1] = prefix .. line:sub(start_idx, last_e)
		end
	end

	while true do
		local first, finish = line:find("%S+", pos)
		if not first then
			break
		end
		local potential = start_idx == 1 and finish or (#prefix + finish - start_idx + 1)
		if potential <= width then
			last_e = finish
		else
			emit()
			start_idx = first
			last_e = finish
		end
		pos = finish + 1
	end
	emit()
	return lines
end

--- Wrap while preserving whitespace, matching tiny-inline-diagnostic's break_line.
--- @param value string
--- @param width integer
--- @param tabstop integer?
--- @return string[]
function M.wrap_preserved(value, width, tabstop)
	value = value:gsub("\t", string.rep(" ", tabstop or 4))
	local lines = {}
	for _, line in ipairs(preserved_lines(value)) do
		for _, wrapped in ipairs(wrap_preserved_line(line, width)) do
			lines[#lines + 1] = wrapped
		end
	end
	return lines
end

return M
