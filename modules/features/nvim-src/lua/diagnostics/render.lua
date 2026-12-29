-- Inline diagnostic layout and extmark rendering.

local related = require("diagnostics.related")
local styles = require("diagnostics.styles")
local uitext = require("ui.text")

local M = {}

local NAMESPACE = vim.api.nvim_create_namespace("UserInlineDiagnostics")
local PRIORITY = 2048
local BREAK_AFTER = 40
local SOFTWRAP = 30

local function format_message(diagnostic)
	local message = type(diagnostic.message) == "string" and diagnostic.message or ""
	if diagnostic.code ~= nil and diagnostic.code ~= vim.NIL and tostring(diagnostic.code) ~= "" then
		message = message .. " [" .. tostring(diagnostic.code) .. "]"
	end
	if type(diagnostic.source) == "string" and diagnostic.source ~= "" then
		message = message .. " (" .. diagnostic.source .. ")"
	end
	return message
end

local function sort_diagnostics(diagnostics)
	table.sort(diagnostics, function(a, b)
		if a.severity ~= b.severity then
			return a.severity < b.severity
		end
		if a._extmark_id and b._extmark_id and a._extmark_id ~= b._extmark_id then
			return a._extmark_id > b._extmark_id
		end
		return a.col < b.col
	end)
end

local function wrap_message(text)
	local lines = uitext.wrap_preserved(text, BREAK_AFTER, 4)
	if #lines == 0 then
		lines[1] = ""
	end
	return lines
end

local function line_severities(diagnostics)
	local severities = {}
	for _, diagnostic in ipairs(diagnostics) do
		severities[#severities + 1] = diagnostic.severity
	end
	table.sort(severities)
	return severities
end

local function non_cursor_chunks(diagnostics, style)
	local diagnostic = diagnostics[1]
	local severity = diagnostic.severity
	local hi = styles.highlight(severity)
	local inv = styles.inverse_highlight(severity, false)
	local chunks = {}
	local lead = styles.lead(style)
	if lead ~= "" then
		chunks[#chunks + 1] = { lead, "InlineDiagPointerNoBg" }
	end
	if style.left ~= "" then
		chunks[#chunks + 1] = { style.left, inv }
	end
	chunks[#chunks + 1] = { " ", hi }

	local severities = line_severities(diagnostics)
	for index = #severities, 2, -1 do
		chunks[#chunks + 1] = { style.diag, styles.mixed_highlight(severities[1], severities[index]) }
	end
	chunks[#chunks + 1] = { style.diag, hi }

	local message = format_message(diagnostic):gsub("[\r\n]+", " ")
	chunks[#chunks + 1] = { " " .. message .. (message ~= "" and " " or ""), hi }
	if style.right ~= "" then
		chunks[#chunks + 1] = { style.right, inv }
	end
	return chunks
end

local function cursor_virtual_lines(diagnostics, need_under, cursorline_visible, style)
	local wrapped = {}
	local max_width = 0
	for index, diagnostic in ipairs(diagnostics) do
		local chunks = wrap_message(format_message(diagnostic))
		wrapped[index] = chunks
		for _, chunk in ipairs(chunks) do
			max_width = math.max(max_width, uitext.width(chunk))
		end
	end

	local lines = {}
	if need_under and style.up_arrow and style.up_arrow ~= "" then
		lines[#lines + 1] = { { "", "None" }, { style.up_arrow, "InlineDiagPointerNoBg" } }
	end

	local lead = styles.lead(style)
	local total = #diagnostics
	for index, diagnostic in ipairs(diagnostics) do
		local severity = diagnostic.severity
		local hi = styles.highlight(severity)
		local inv = styles.inverse_highlight(severity, cursorline_visible and index == 1 and not need_under)
		local body_inv = styles.inverse_highlight(severity, false)
		local chunks = wrapped[index]
		local is_related = diagnostic.is_related or false

		for chunk_index, raw in ipairs(chunks) do
			local padded = uitext.pad(raw, max_width)
			local line = {}
			if chunk_index == 1 then
				if index == 1 and not need_under and lead ~= "" then
					local group = style.arrow and style.arrow ~= "" and "InlineDiagPointer" or "None"
					line[#line + 1] = { lead, group }
				end
				if is_related then
					line[#line + 1] = { "  ", hi }
					line[#line + 1] = { "↳ ", hi }
					line[#line + 1] = { padded .. " ", hi }
				else
					if index == 1 and style.left ~= "" then
						line[#line + 1] = { style.left, inv }
					end
					line[#line + 1] = { " ", hi }
					line[#line + 1] = { style.diag, hi }
					line[#line + 1] = { " " .. padded .. " ", hi }
				end
				if #chunks == 1 and index == total and style.right ~= "" then
					line[#line + 1] = { style.right, is_related and body_inv or inv }
				end
			else
				if is_related then
					line[#line + 1] = { "    " .. padded .. " ", hi }
				else
					local vertical = chunk_index == #chunks and style.vertical_end or style.vertical
					line[#line + 1] = { vertical, hi }
					line[#line + 1] = { " " .. padded .. " ", hi }
				end
				if index == total and chunk_index == #chunks and style.right ~= "" then
					line[#line + 1] = { style.right, body_inv }
				end
			end
			lines[#lines + 1] = line
		end
	end
	return lines
end

--- @param bufnr integer?
function M.clear_buffer(bufnr)
	if bufnr and vim.api.nvim_buf_is_valid(bufnr) then
		vim.api.nvim_buf_clear_namespace(bufnr, NAMESPACE, 0, -1)
	end
end

function M.clear_all()
	for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
		M.clear_buffer(bufnr)
	end
end

local function set_eol_mark(bufnr, lnum, chunks)
	vim.api.nvim_buf_set_extmark(bufnr, NAMESPACE, lnum - 1, 0, {
		virt_text = chunks,
		virt_text_pos = "eol",
		priority = PRIORITY,
		strict = false,
	})
end

local function padded_line(chunks, col)
	if col <= 0 then
		return chunks
	end
	local padded = { { string.rep(" ", col), "None" } }
	vim.list_extend(padded, chunks)
	return padded
end

local function place_first_line(bufnr, lnum, chunks, win_col)
	vim.api.nvim_buf_set_extmark(bufnr, NAMESPACE, lnum - 1, 0, {
		virt_text = chunks,
		virt_text_pos = "eol",
		virt_text_win_col = win_col,
		priority = PRIORITY,
		strict = false,
	})
end

local function place_lines(bufnr, lnum, lines, need_under, win_col, signs_offset, line_count, style, overlay)
	if #lines == 0 then
		return
	end
	local arrow_line = style.up_arrow ~= nil and style.up_arrow ~= ""
	local header_index = arrow_line and 2 or 1
	local body_offset = (uitext.width(style.left) + uitext.width(style.arrow or "") > 0) and 1 or 0

	local function column(index)
		if need_under then
			if index == header_index or (arrow_line and index == 1) then
				return 0
			end
			return body_offset
		end
		return index == 1 and win_col or win_col + signs_offset
	end

	if not overlay then
		local first = 1
		if not need_under then
			place_first_line(bufnr, lnum, lines[1], win_col)
			first = 2
		end
		local virt_lines = {}
		for index = first, #lines do
			virt_lines[#virt_lines + 1] = padded_line(lines[index], column(index))
		end
		if #virt_lines > 0 then
			vim.api.nvim_buf_set_extmark(bufnr, NAMESPACE, lnum - 1, 0, {
				virt_lines = virt_lines,
				priority = PRIORITY,
				strict = false,
			})
		end
		return
	end

	local start_line = need_under and lnum + 1 or lnum
	local overflow = {}
	for index, chunks in ipairs(lines) do
		local col = column(index)
		local target = start_line + index - 1
		if target <= line_count then
			local options = {
				virt_text = chunks,
				priority = PRIORITY,
				strict = false,
			}
			if index == 1 and not need_under then
				options.virt_text_pos = "eol"
				options.virt_text_win_col = win_col
			else
				options.virt_text_pos = "overlay"
				options.virt_text_win_col = col
			end
			vim.api.nvim_buf_set_extmark(bufnr, NAMESPACE, target - 1, 0, options)
		else
			overflow[#overflow + 1] = padded_line(chunks, col)
		end
	end

	if #overflow > 0 then
		vim.api.nvim_buf_set_extmark(bufnr, NAMESPACE, line_count - 1, 0, {
			virt_lines = overflow,
			priority = PRIORITY,
			strict = false,
		})
	end
end

--- @param bufnr integer
--- @return integer|nil
function M.window_for(bufnr)
	local current = vim.api.nvim_get_current_win()
	if vim.api.nvim_win_get_buf(current) == bufnr and vim.api.nvim_win_get_config(current).relative == "" then
		return current
	end
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		if
			win ~= current
			and vim.api.nvim_win_is_valid(win)
			and vim.api.nvim_win_get_buf(win) == bufnr
			and vim.api.nvim_win_get_config(win).relative == ""
		then
			return win
		end
	end
	return nil
end

--- @param bufnr integer
--- @param win integer
--- @param style table
--- @param overlay boolean
function M.window(bufnr, win, style, overlay)
	local diagnostics = vim.diagnostic.get(bufnr)
	if #diagnostics == 0 then
		return
	end
	sort_diagnostics(diagnostics)

	vim.api.nvim_win_call(win, function()
		local first = vim.fn.line("w0")
		local last = vim.fn.line("w$")
		local cursor_line = vim.fn.line(".")
		local win_width = vim.api.nvim_win_get_width(win)
		local cursorline_visible = vim.wo.cursorline and vim.wo.cursorlineopt ~= "number"
		local view = vim.fn.winsaveview()
		local win_col = vim.fn.virtcol("$") - view.leftcol
		local line_count = vim.api.nvim_buf_line_count(bufnr)
		local by_line = {}

		for _, diagnostic in ipairs(diagnostics) do
			local lnum = diagnostic.lnum + 1
			local bucket = by_line[lnum]
			if bucket then
				bucket[#bucket + 1] = diagnostic
			else
				by_line[lnum] = { diagnostic }
			end
		end

		local cursor_diags = by_line[cursor_line] or {}
		if #cursor_diags > 0 then
			if vim.fn.foldclosed(cursor_line) == -1 then
				local ok, virtcol_end = pcall(vim.fn.virtcol, "$")
				local line_width = ok and (virtcol_end - 1) or 0
				local need_under = line_width > win_width - SOFTWRAP
				local lines = cursor_virtual_lines(related.expand(cursor_diags), need_under, cursorline_visible, style)
				local lead = styles.lead(style)
				local signs_offset = uitext.width(lead) + uitext.width(style.left)
				place_lines(bufnr, cursor_line, lines, need_under, win_col, signs_offset, line_count, style, overlay)
			end
		else
			for lnum = first, last do
				local line_diags = by_line[lnum]
				if line_diags and #line_diags > 0 and vim.fn.foldclosed(lnum) == -1 then
					set_eol_mark(bufnr, lnum, non_cursor_chunks(line_diags, style))
				end
			end
		end
	end)
end

return M
