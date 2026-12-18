# Neovim configuration

The tracked copy of `~/.config/nvim`. A lean setup for Neovim 0.11+ with native
LSP (no lsp-zero or lspconfig), nvim-cmp completion, treesitter, and lazy.nvim.
Languages: Zig, Go, Python, C# (Roslyn), JSON, and YAML.

## Layout

| Path | Purpose |
| --- | --- |
| `init.lua` | Loads `core` and the lazy.nvim bootstrap |
| `lua/core/` | Options (`set.lua`), keymaps (`keymaps.lua`), and LSP setup (`lsp.lua`) |
| `lua/lsp/` | One file per language server: command, filetypes, root markers, settings |
| `lua/plugins/` | One lazy.nvim spec per plugin or group |
| `lua/config/lazy.lua` | Bootstraps lazy.nvim |
| `lazy-lock.json` | Pinned plugin commits |

## Keymaps

| Key | Action |
| --- | --- |
| `<C-p>` | Find files |
| `<leader>ff` | Search text in files (live grep) |
| `<C-n>` / `<leader>n` | Toggle file tree / reveal current file |
| `<leader>u` | Undo tree |
| `<leader>gs` | Git status (fugitive) |
| `<leader>gh` / `<leader>gf` | Repo history / history of this file |
| `<leader>dvo` / `<leader>dvc` | Open / close the diff view |
| `gd` / `gD` | Goto definition / declaration (LSP) |
| `grr` / `gri` / `grn` / `gra` | References / implementation / rename / code action (Neovim defaults) |
| `grf` | Format buffer (LSP) |
| `K` | Hover docs |
| `[d` / `]d` | Previous / next diagnostic |
| `<leader>e` | Line diagnostics |

`<C-w>` stays Vim's window prefix, and `<leader>e` is for diagnostics, which is
why the tree uses `<C-n>`.

## Install on a new machine

1. Install Neovim, `git`, a C compiler, and the `tree-sitter` CLI. The distro
   scripts below cover the first three.
2. Install the Nerd Font and select it in your terminal. On Arch:
   `pacman -S ttf-jetbrains-mono-nerd`. On Fedora, `fedora/install-nerd-font.sh`
   fetches JetBrainsMono.
3. Run the wrapper for your distro:

   ```bash
   ./arch/installation/install-neovim.sh     # or: ./fedora/install-neovim.sh
   ```

   Each wrapper installs Neovim and its build tools, then runs
   `distro-independent/install-neovim-config.sh`, which asks for confirmation
   before it changes anything.

4. Start `nvim` once. lazy.nvim installs the plugins at the commits in
   `lazy-lock.json`.
5. Install the language servers:

   ```vim
   :MasonInstall roslyn-language-server pyright json-lsp yaml-language-server gopls
   ```

   - `zls` (Zig) comes from your package manager, not Mason.
   - `gopls` needs the Go toolchain (`go`) on your PATH.
   - Roslyn needs the `dotnet` SDK.

`lua/core/set.lua` adds Mason's `bin` directory to `PATH`, so the Mason servers
resolve by name.

**By default the config is a symlink:** `~/.config/nvim` points at this
directory, so edits in Neovim show up as changes in this repository. An existing
config is moved to `nvim.backup.<timestamp>` first. Pass `--copy` to the install
script to copy instead.

## Windows (WSL)

The config runs unchanged inside WSL2. Everything below happens in the WSL
shell, not in Windows, except the font.

1. **Install WSL** from an administrator PowerShell, then restart:

   ```powershell
   wsl --install -d Ubuntu
   ```

2. **Install the packages.** Ubuntu's `apt` Neovim may be older than 0.11, so
   install Neovim from the release archive (step 3) and not from `apt`:

   ```bash
   sudo apt update
   sudo apt install -y git gcc make ripgrep wl-clipboard
   ```

   `gcc` and `make` are needed to compile the treesitter parsers.
   `wl-clipboard` lets Neovim use the Windows clipboard through WSLg.

3. **Install Neovim 0.11+.** Check the
   [release page](https://github.com/neovim/neovim/releases) for the current
   archive name, then:

   ```bash
   curl -LO https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz
   tar -xzf nvim-linux-x86_64.tar.gz -C ~/.local
   echo 'export PATH="$HOME/.local/nvim-linux-x86_64/bin:$PATH"' >> ~/.bashrc
   exec bash
   nvim --version | head -1      # must show 0.11 or newer
   ```

4. **Install the tree-sitter CLI.** Download `tree-sitter-linux-x64.gz` from the
   [tree-sitter releases](https://github.com/tree-sitter/tree-sitter/releases),
   decompress it to `~/.local/bin/tree-sitter`, and make it executable. Or, if
   Node is installed, run `npm install -g tree-sitter-cli`.

5. **Install zls** (Zig only) from the
   [zls releases](https://github.com/zigtools/zls/releases) into `~/.local/bin`.

6. **Clone the repository into the WSL home directory**, not under `/mnt/c`.
   Neovim and lazy.nvim are much slower on the Windows drives.

   ```bash
   git clone <repository-url> ~/miscellaneous
   ~/miscellaneous/distro-independent/install-neovim-config.sh
   ```

   The script links `~/.config/nvim` to `config/nvim` in the clone, as
   described above.

7. **Install the Nerd Font on Windows.** The terminal runs on Windows, so the
   font must be installed there, not in WSL. Install JetBrainsMono Nerd Font
   from [nerdfonts.com](https://www.nerdfonts.com/font-downloads), then select it
   in Windows Terminal's profile settings. `fedora/install-nerd-font.sh` installs
   into the Linux home directory, which Windows cannot see, so do not use it
   here.

8. **Start `nvim`** once, so lazy.nvim installs the plugins. Then install the
   language servers as in step 5 of the section above.

Check the setup with `:checkhealth`. Look at `provider` for the clipboard and
`vim.lsp` for the servers.

## Updating the tracked copy

With the symlink, just commit. After a `--copy` install, sync the changes back
first:

```bash
rsync -a --delete ~/.config/nvim/ config/nvim/ --exclude README.md
```

Requires **Neovim 0.11+** (`vim.lsp.config()`, `vim.lsp.enable()`,
`vim.diagnostic.jump()`).
