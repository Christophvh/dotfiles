-- Vite+ project root (has `vp` locally); oxfmt then runs through `vp fmt` with the
-- `fmt` block from vite.config.ts.
local function vp_root(dir)
	local bin = vim.fs.find("node_modules/.bin/vp", { path = dir, upward = true })[1]
	return bin and vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(bin)))
end

-- One formatter per project: Vite+ → vp_fmt, oxfmt config/install → oxfmt, else prettierd.
local function js_formatter(ctx)
	if vp_root(ctx.dirname) then
		return "vp_fmt"
	end
	if vim.fs.root(ctx.dirname, { ".oxfmtrc.json", ".oxfmtrc.jsonc", "oxfmt.config.ts", "node_modules/.bin/oxfmt" }) then
		return "oxfmt"
	end
	return "prettierd"
end

local function only_if(name)
	return function(_, ctx)
		return js_formatter(ctx) == name
	end
end

local eslint_configs = {
	"eslint.config.js",
	"eslint.config.mjs",
	"eslint.config.cjs",
	"eslint.config.ts",
	".eslintrc.js",
	".eslintrc.cjs",
	".eslintrc.yaml",
	".eslintrc.yml",
	".eslintrc.json",
	".eslintrc",
}

-- oxlint equivalent of eslint_d's autofix: same as :LspOxlintFixAll, but waits so the
-- fixes land before formatting.
local function oxlint_fix_all(bufnr)
	local client = vim.lsp.get_clients({ bufnr = bufnr, name = "oxlint" })[1]
	if client then
		client:request_sync("workspace/executeCommand", {
			command = "oxc.fixAll",
			arguments = { { uri = vim.uri_from_bufnr(bufnr) } },
		}, 1000, bufnr)
	end
end

local js_chain = { "eslint_d", "vp_fmt", "oxfmt", "prettierd" }
local fmt_chain = { "vp_fmt", "oxfmt", "prettierd" }

return {
	{
		"stevearc/conform.nvim",
		dependencies = { "zapling/mason-conform.nvim" },
		event = { "BufWritePre" },
		cmd = { "ConformInfo" },
		opts = {
			-- eslint_d: autofixes Prettier never does (unused imports, prefer-const, …); skipped
			-- in projects without ESLint (e.g. Vite+/oxlint).
			-- vp_fmt / oxfmt / prettierd: exactly one runs, see js_formatter.
			formatters_by_ft = {
				lua = { "stylua" },
				typescript = js_chain,
				typescriptreact = js_chain,
				javascript = js_chain,
				javascriptreact = js_chain,
				yaml = fmt_chain,
				json = fmt_chain,
				html = fmt_chain,
				scss = fmt_chain,
				css = fmt_chain,
				markdown = fmt_chain,
			},
			formatters = {
				vp_fmt = {
					command = function(_, ctx)
						local root = vp_root(ctx.dirname)
						return root and root .. "/node_modules/.bin/vp" or "vp"
					end,
					args = { "fmt", "--stdin-filepath", "$FILENAME" },
					stdin = true,
					cwd = function(_, ctx)
						return vp_root(ctx.dirname)
					end,
					condition = only_if("vp_fmt"),
				},
				oxfmt = { condition = only_if("oxfmt") },
				prettierd = { condition = only_if("prettierd") },
				eslint_d = {
					condition = function(_, ctx)
						return vim.fs.root(ctx.dirname, eslint_configs) ~= nil
					end,
				},
			},
			format_on_save = function(bufnr)
				oxlint_fix_all(bufnr)
				return { timeout_ms = 3000, lsp_format = "fallback" }
			end,
			notify_on_error = true,
		},
		config = function(_, opts)
			require("conform").setup(opts)
			require("mason-conform").setup()
		end,
	},
}
