-- Drop "Unnecessary"-tagged diagnostics when biome handles linting
local function filter_diagnostics(err, result, ctx)
	local bufnr = vim.uri_to_bufnr(result.uri)
	if #vim.lsp.get_clients({ bufnr = bufnr, name = "biome" }) > 0 then
		result.diagnostics = vim.tbl_filter(function(d)
			if d.tags then
				for _, tag in ipairs(d.tags) do
					if tag == 1 then
						return false
					end
				end
			end
			return true
		end, result.diagnostics)
	end
	return vim.lsp.handlers["textDocument/publishDiagnostics"](err, result, ctx)
end

return {
	cmd = { "vtsls", "--stdio" },
	filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
	root_markers = { "tsconfig.json", "jsconfig.json", "package.json", ".git" },
	handlers = {
		["textDocument/publishDiagnostics"] = filter_diagnostics,
	},
	settings = {
		typescript = {
			inlayHints = {
				parameterNames = { enabled = "literals" },
				functionLikeReturnTypes = { enabled = true },
				enumMemberValues = { enabled = true },
			},
		},
		javascript = {
			inlayHints = {
				parameterNames = { enabled = "literals" },
				functionLikeReturnTypes = { enabled = true },
				enumMemberValues = { enabled = true },
			},
		},
	},
}
