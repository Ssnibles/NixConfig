-- Related LSP diagnostics shown as extra inline lines.

local M = {}

local MAX_RELATED = 3

local function for_diagnostic(diagnostic)
	local related = diagnostic.user_data and diagnostic.user_data.lsp and diagnostic.user_data.lsp.relatedInformation
	if not related or #related == 0 then
		return {}
	end
	local result = {}
	for index, info in ipairs(related) do
		if index > MAX_RELATED then
			break
		end
		if info.message and info.message ~= "" then
			local location = ""
			if info.location and info.location.uri then
				local ok, filename = pcall(vim.uri_to_fname, info.location.uri)
				if ok and type(filename) == "string" then
					local short = vim.fn.fnamemodify(filename, ":t")
					local start = info.location.range and info.location.range.start
					if start and type(start.line) == "number" then
						location = (" [%s:%d]"):format(short, start.line + 1)
					else
						location = (" [%s]"):format(short)
					end
				end
			end
			result[#result + 1] = {
				message = info.message .. location,
				severity = diagnostic.severity,
				lnum = diagnostic.lnum,
				col = diagnostic.col,
				is_related = true,
			}
		end
	end
	return result
end

--- @param diagnostics table[]
--- @return table[]
function M.expand(diagnostics)
	local result = {}
	for _, diagnostic in ipairs(diagnostics) do
		result[#result + 1] = diagnostic
		vim.list_extend(result, for_diagnostic(diagnostic))
	end
	return result
end

return M
