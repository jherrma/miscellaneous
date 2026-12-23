return {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false, -- main does not support lazy-loading
    build = ":TSUpdate",
    config = function()
        local ts = require("nvim-treesitter")
        ts.setup({})
        local languages = {
            -- shells
            "bash",
            "zsh",
            "powershell",

            -- programming languages
            "lua",
            "c",
            "c_sharp",
            "go",
            "gomod",
            "gosum",
            "zig",
            "typescript",
            "python",

            -- IaC
            "terraform",
            "helm",

            -- git
            "git_config",
            "gitignore",
            "git_rebase",
            "gitcommit",

            -- structured files
            "json",
            "yaml",
            "markdown",
            "markdown_inline",
            "xml",
            "latex",
            "html",
            "css",
            "scss",
        }
        ts.install(languages)

        -- main no longer auto-enables anything: start highlighting / indent per filetype.
        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup("treesitter-start", { clear = true }),
            callback = function(args)
                if pcall(vim.treesitter.start, args.buf) then
                    vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                end
            end,
        })
    end,
}
