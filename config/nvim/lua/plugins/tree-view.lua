return {
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" }, -- needs a Nerd Font
    cmd = { "NvimTreeToggle", "NvimTreeOpen", "NvimTreeFocus", "NvimTreeFindFile", "NvimTreeFindFileToggle" },
    keys = {
        -- <C-n> is the nvim-tree convention. Deliberately NOT <C-w>, which is
        -- Vim's window prefix, nor <leader>e, already bound to diagnostics.
        { "<C-n>", "<cmd>NvimTreeToggle<cr>", desc = "File tree" },
        { "<leader>n", "<cmd>NvimTreeFindFileToggle<cr>", desc = "File tree (reveal current file)" },
    },
    config = function()
        require("nvim-tree").setup({
            hijack_cursor = true, -- keep the cursor on the filename, not column 0
            sync_root_with_cwd = true,
            view = { width = 34 },
            renderer = {
                group_empty = true, -- collapse a/b/c chains into one line
                -- Full icons: fedora/install-nerd-font.sh puts JetBrainsMono Nerd
                -- Font in place, so the devicon glyphs render properly.
                icons = {
                    show = { file = true, folder = true, folder_arrow = true, git = true },
                },
                indent_markers = { enable = true },
            },
            filters = { dotfiles = false, custom = { "^\\.git$" } },
            git = { enable = true },
            actions = { open_file = { quit_on_open = false } },
        })
    end,
}
