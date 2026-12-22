return {
    "nvim-telescope/telescope.nvim",
    version = "*",
    dependencies = {
        "nvim-lua/plenary.nvim",
        -- optional but recommended
        { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
    },
    cmd = "Telescope",
    keys = {
        { "<C-p>", "<cmd>Telescope find_files<cr>", desc = "Find Files" },
        {
            "<leader>ff",
            function()
                require("telescope.builtin").live_grep({ additional_args = { "--fixed-strings" } })
            end,
            desc = "Search within Files (literal)",
        },
    },
}
