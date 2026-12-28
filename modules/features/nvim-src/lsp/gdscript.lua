-- GDScript: Godot's built-in language server listens on port 6005 only while
-- the editor is open, so probe the port before attaching.
local host = "127.0.0.1"
local port = 6005

local function listen(callback)
	local socket = vim.uv.new_tcp()
	local timer = vim.uv.new_timer()
	local done = false

	local function finish(ok)
		if done then
			return
		end
		done = true
		timer:stop()
		pcall(timer.close, timer)
		pcall(socket.close, socket)
		callback(ok)
	end

	timer:start(250, 0, function()
		finish(false)
	end)
	socket:connect(host, port, function(err)
		finish(err == nil)
	end)
end

return {
	cmd = vim.lsp.rpc.connect(host, port),
	filetypes = { "gdscript" },
	root_dir = function(bufnr, on_dir)
		local root = vim.fs.root(bufnr, { "project.godot" })
		if not root then
			return
		end
		listen(function(ok)
			if ok then
				on_dir(root)
			end
		end)
	end,
}
