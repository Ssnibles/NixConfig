-- Inline diagnostic styles, highlight names and saved style selection.

local M = {}

local STYLES = {
	arrow = {
		left = "",
		right = "",
		diag = "●",
		arrow = "    ",
		up_arrow = "    ",
		vertical = " │",
		vertical_end = " └",
	},
	inline = {
		left = "",
		right = "",
		diag = "●",
		gap = " ",
		vertical = " │",
		vertical_end = " └",
	},
	minimal = {
		left = "",
		right = "",
		diag = "●",
		gap = " ",
		vertical = " │",
		vertical_end = " └",
	},
}

local ORDER = { "arrow", "inline", "minimal" }
local SEVERITY_NAMES = { "Error", "Warn", "Info", "Hint" }
local STATE_FILE = "diagnostic-style"

local function state_path()
	return vim.fs.joinpath(vim.fn.stdpath("state"), STATE_FILE)
end

local function read_saved_style()
	local ok, lines = pcall(vim.fn.readfile, state_path())
	if ok and lines and lines[1] and STYLES[lines[1]] then
		return lines[1]
	end
	return "arrow"
end

--- @return string name
--- @return table style
function M.load()
	local name = read_saved_style()
	return name, STYLES[name]
end

--- @param name string
--- @return table|nil
function M.get(name)
	return STYLES[name]
end

--- @return string[]
function M.order()
	return ORDER
end

--- @param name string
function M.save(name)
	local dir = vim.fn.stdpath("state")
	pcall(vim.fn.mkdir, dir, "p")
	local ok, result = pcall(vim.fn.writefile, { name }, state_path())
	if not ok or result ~= 0 then
		vim.notify("Could not save diagnostic style", vim.log.levels.WARN)
	end
end

--- @param overrides table<string, table>?
function M.configure(overrides)
	for name, values in pairs(overrides or {}) do
		if not STYLES[name] then
			STYLES[name] = vim.deepcopy(STYLES.arrow)
			ORDER[#ORDER + 1] = name
		end
		STYLES[name] = vim.tbl_deep_extend("force", STYLES[name], values)
	end
end

--- @param severity integer
--- @return string
function M.severity_name(severity)
	return SEVERITY_NAMES[severity] or "Error"
end

--- @param severity integer
--- @return string
function M.highlight(severity)
	return "InlineDiag" .. M.severity_name(severity)
end

--- @param severity integer
--- @param with_bg boolean
--- @return string
function M.inverse_highlight(severity, with_bg)
	return "InlineDiagInv" .. M.severity_name(severity) .. (with_bg and "" or "NoBg")
end

--- @param primary integer
--- @param secondary integer
--- @return string
function M.mixed_highlight(primary, secondary)
	return "InlineDiag" .. M.severity_name(secondary) .. "Mix" .. M.severity_name(primary)
end

--- @param style table
--- @return string
function M.lead(style)
	return style.arrow and style.arrow ~= "" and style.arrow or style.gap or ""
end

return M
