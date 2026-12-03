-- Small user commands.

-- Single quotes: a double quote starts a comment in the Ex command line.
vim.api.nvim_create_user_command("Mes", "new | put =execute('messages')", {})
