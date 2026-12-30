-- Theme: a flat palette on mini.base16, plus fold text. The highlight groups
-- are data and live in theme/highlights.lua.

local uitext = require("ui.text")

local M = {}

-- Root has no Hjem palette, so keep the default dark vague palette as fallback.
local fallback = {
	isDark = true,
	bg = "#141415",
	fg = "#cdcdcd",
	comment = "#606079",
	bgSubtle = "#252530",
	border = "#2e2e3c",
	blue = "#6e94b2",
	purple = "#bb9dbd",
	green = "#7fa563",
	red = "#d8647e",
	yellow = "#f3be7c",
	cyan = "#b4d4cf",
	orange = "#e8b589",
	magenta = "#c48282",
	selection = "#2d2d3f",
	search = "#1e2e40",
}

local function blend(fg, bg, alpha)
	local function parse(hex)
		hex = hex:gsub("#", "")
		return tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
	end
	local r1, g1, b1 = parse(fg)
	local r2, g2, b2 = parse(bg)
	return string.format(
		"#%02x%02x%02x",
		math.floor(r1 * alpha + r2 * (1 - alpha) + 0.5),
		math.floor(g1 * alpha + g2 * (1 - alpha) + 0.5),
		math.floor(b1 * alpha + b2 * (1 - alpha) + 0.5)
	)
end

local function load_generated()
	local path = vim.fs.joinpath(vim.fn.stdpath("data"), "nvim-palette.lua")
	local chunk = loadfile(path)
	if not chunk then
		return nil
	end
	local ok, palette = pcall(chunk)
	if not ok or type(palette) ~= "table" or not (palette.bg and palette.fg and palette.red and palette.purple) then
		return nil
	end
	palette.magenta = blend(palette.red, palette.bg, 0.65)
	palette.selection = blend(palette.purple, palette.bg, 0.18)
	palette.search = blend(palette.blue, palette.bg, 0.15)
	return palette
end

M.colours = load_generated() or fallback

function M.setup()
	local c = M.colours
	vim.o.background = (c.isDark == false) and "light" or "dark"

	require("mini.base16").setup({
		palette = {
			base00 = c.bg,
			base01 = c.bg,
			base02 = c.bg,
			base03 = c.comment,
			base04 = c.comment,
			base05 = c.fg,
			base06 = c.fg,
			base07 = c.fg,
			base08 = c.red,
			base09 = c.orange,
			base0A = c.yellow,
			base0B = c.green,
			base0C = c.cyan,
			base0D = c.blue,
			base0E = c.purple,
			base0F = c.magenta,
		},
	})

	require("theme.highlights").set(c, blend)

	-- mini.base16 clears this, so set it last so plugins can detect the scheme.
	vim.g.colors_name = "minischeme"
end

--- Fold text: the first line, truncated to leave room for the rule and the
--- line count, then padded with the rule.
function M.fold_text()
	local width = math.max(vim.fn.winwidth(0) - vim.fn.getwinvar(0, "&numberwidth") - 6, 1)
	local folded = (" %d lines "):format(vim.v.foldend - vim.v.foldstart + 1)
	local line = vim.fn.getline(vim.v.foldstart):gsub("\t", string.rep(" ", vim.fn.shiftwidth()))
	local text = uitext.truncate(line, math.max(width - #folded - 1, 1))
	local padding = math.max(width - uitext.strwidth(text) - #folded, 1)
	return text .. string.rep("─", padding) .. folded
end

return M
