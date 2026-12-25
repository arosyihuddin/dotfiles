# Neovim configuration

This directory contains the LazyVim-based Neovim configuration linked to `~/.config/nvim` by the root `configure.sh` script. Plugin versions are pinned in `lazy-lock.json`.

## Structure

- `init.lua` – Neovim entry point.
- `lua/config/` – editor options, keymaps, and Lazy.nvim setup.
- `lua/plugins/` – custom plugin specifications and configuration.
- `lazy-lock.json` – pinned plugin revisions.
- `lazyvim.json` – LazyVim configuration metadata.
- `stylua.toml` – StyLua formatting configuration.

## Included customization

- TokyoNight Moon colorscheme with transparent UI surfaces.
- Snacks dashboard, file explorer, and picker; file search includes hidden files.
- Automatic session save and restore through `auto-session`.
- Sidekick CLI integration for configured coding agents.
- WakaTime, LSP customization, formatting, testing, database, and editing utilities provided by the plugin configuration.
- Absolute line numbers, mouse support, and extended terminal scrollback.

Language-server and formatter availability depends on the installed tools and the relevant LazyVim/Mason configuration. System development dependencies are listed separately in `../dependencies/arch.development` and are not installed by default.

## Setup

From the repository root:

```sh
./configure.sh --configure nvim
```

To synchronize plugins after setup:

```sh
./configure.sh --bootstrap nvim
```

The bootstrap action runs `Lazy! sync` when Neovim is available. It can access the network and change plugin versions; review `lazy-lock.json` changes before committing.

## Useful keymaps

- `<leader>ff` and `<leader><space>` – find files, including hidden files.
- `jk` in Insert mode – return to Normal mode.
- `<leader>aa` – open the Sidekick agent menu.
- `<leader>aq` – close the current Sidekick session.
- `<C-.>` – toggle Sidekick.
- `<leader>co` – organize TypeScript imports.
- `<leader>cM` – add missing TypeScript imports.
- `<leader>cu` – remove unused TypeScript imports.
- `<leader>cD` – apply TypeScript fixes.

Leader-key behavior and additional mappings may also come from LazyVim and installed plugins. Inspect `lua/config/keymaps.lua` and `lua/plugins/` for the current source of truth.
