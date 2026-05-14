return {
	cmd = { "tailwindcss-language-server", "--stdio" },
	filetypes = {
		"html", "css", "scss", "less",
		"javascript", "javascriptreact", "typescript", "typescriptreact",
		"vue", "svelte", "astro",
	},
	root_markers = { "tailwind.config.js", "tailwind.config.cjs", "tailwind.config.mjs", "tailwind.config.ts", ".git" },
	settings = {
		tailwindCSS = {
			validate = true,
		},
	},
}
