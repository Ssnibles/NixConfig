return {
	cmd = { "harper-ls", "--stdio" },
	filetypes = { "gitcommit", "jjdescription", "markdown", "org", "text", "tex", "typst" },
	root_markers = { ".git" },
	settings = {
		["harper-ls"] = {
			dialect = "British",
		},
	},
}
