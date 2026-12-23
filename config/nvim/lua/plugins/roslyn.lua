return {
    {
        "seblyng/roslyn.nvim",
        ft = "cs",
        dependencies = { "mason-org/mason.nvim" },
        config = function()
            local ok_cmp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
            if ok_cmp then
                vim.lsp.config("roslyn", { capabilities = cmp_lsp.default_capabilities() })
            end
            require("roslyn").setup({})
        end,
    },
}
