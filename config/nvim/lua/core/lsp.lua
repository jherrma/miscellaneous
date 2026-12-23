local ok_cmp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
local capabilities = ok_cmp and cmp_lsp.default_capabilities() or vim.lsp.protocol.make_client_capabilities()

vim.lsp.config("*", { capabilities = capabilities })

-- languages
vim.lsp.config("zls", require("lsp.zls"))
vim.lsp.config("gopls", require("lsp.go"))
vim.lsp.config("pyright", require("lsp.python"))

-- structured files
vim.lsp.config("json", require("lsp.json"))
vim.lsp.config("yaml", require("lsp.yaml"))

vim.lsp.enable({
    -- languages
    "zls",
    "gopls",
    "pyright",
    -- c_sharp is handled by the roslyn plugin

    -- structured files
    "json",
    "yaml",
})

-- Default lsp config
-- "gcc" Toggle line comment
-- "gc"  in Visual model toggles comment for selection
-- "gc{motion}" like gcip to toggle for paragraph
--
-- "gra" (Normal and Visual mode) is mapped to |vim.lsp.buf.code_action()|
-- "gri" is mapped to |vim.lsp.buf.implementation()|
-- "grn" is mapped to |vim.lsp.buf.rename()|
-- "grr" is mapped to |vim.lsp.buf.references()|
-- "grt" is mapped to |vim.lsp.buf.type_definition()|
-- "grx" is mapped to |vim.lsp.codelens.run()|
-- "gO" is mapped to |vim.lsp.buf.document_symbol()|

vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("lsp-attach", { clear = true }),
    callback = function(args)
        local map = function(keys, fn, desc)
            vim.keymap.set("n", keys, fn, { buffer = args.buf, desc = "LSP: " .. desc })
        end
        map("gd", vim.lsp.buf.definition, "Goto definition")
        map("gD", vim.lsp.buf.declaration, "Goto declaration")
        map("K", vim.lsp.buf.hover, "Hover docs")
        map("grf", vim.lsp.buf.format, "Format code")
        map("<leader>e", vim.diagnostic.open_float, "Line diagnostics")
        map("[d", function()
            vim.diagnostic.jump({ count = -1 })
        end, "Prev diagnostic")
        map("]d", function()
            vim.diagnostic.jump({ count = 1 })
        end, "Next diagnostic")
    end,
})
