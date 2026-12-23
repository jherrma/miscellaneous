return {
    cmd = { vim.fn.stdpath("data") .. "/mason/bin/pyright-langserver", "--stdio" },
    filetypes = { "python" },
    root_markers = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", "pyrightconfig.json", ".git" },
    settings = {
        python = { analysis = { autoSearchPaths = true, useLibraryCodeForTypes = true } },
    },
}
