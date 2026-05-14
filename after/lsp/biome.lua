return {
	cmd = function(dispatchers, config)
		local cmd = "biome"
		local local_cmd = config.root_dir and config.root_dir .. "/node_modules/.bin/biome"
		if local_cmd and vim.fn.executable(local_cmd) == 1 then
			cmd = local_cmd
		end
		return vim.lsp.rpc.start({ cmd, "lsp-proxy" }, dispatchers)
	end,
	filetypes = {
		"javascript", "javascriptreact", "typescript", "typescriptreact",
		"json", "jsonc", "css", "graphql",
	},
	root_dir = function(bufnr, on_dir)
		local root = vim.fs.root(bufnr, { "biome.json", "biome.jsonc" })
		if not root then return end
		-- Only start if biome is actually available (local or global)
		local local_biome = root .. "/node_modules/.bin/biome"
		if vim.fn.executable(local_biome) == 1 or vim.fn.executable("biome") == 1 then
			on_dir(root)
		end
	end,
}
