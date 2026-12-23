return {
    cmd = { vim.fn.stdpath("data") .. "/mason/bin/yaml-language-server", "--stdio" },
    filetypes = { "yaml", "yaml.docker-compose", "yaml.gitlab" },
    root_markers = { ".git" },
    settings = {
        yaml = { format = { enable = true } },
    },
}
