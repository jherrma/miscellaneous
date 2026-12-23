return {
    "sindrets/diffview.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory", "DiffviewToggleFiles" },
    keys = {
        { "<leader>dvo", "<cmd>DiffviewOpen<cr>", desc = "Git: diff view (working tree)" },
        { "<leader>dvc", "<cmd>DiffviewClose<cr>", desc = "Git: close diff view" },
        { "<leader>gh", "<cmd>DiffviewFileHistory<cr>", desc = "Git: repo history" },
        { "<leader>gf", "<cmd>DiffviewFileHistory --follow %<cr>", desc = "Git: history of this file" },
    },
    opts = {
        use_icons = true,
        enhanced_diff_hl = true,
    },
}
