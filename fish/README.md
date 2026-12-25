# Fish Shell Setup

Opinionated Fish configuration with aliases, Bun/NVM paths, and Starship prompt integration. This directory mirrors `~/.config/fish` and is symlinked via `../configure.sh`.

## Components
- `config.fish` – cleans greeting, configures optional tool paths, exports Bun paths, sets the NVM default (`v22.21.0`), and initializes Starship when available.
- `conf.d/uv.env.fish` – loads the environment exported by `uv` when present.
- `fish_plugins` – Fisher plugin manifest (currently `jorgebucaran/fisher`, `jorgebucaran/nvm.fish`).
- `conf.d/`, `completions/`, `functions/`, `themes/` – place additional Fish scripts, autoloaded by Fish.

## Requirements
- Fish shell installed and set as login shell if desired.
- [Fisher](https://github.com/jorgebucaran/fisher) for plugin sync.
- Required prompt/listing tools: `starship` and `lsd`.
- Optional binaries: `bun`, `fnm`/`nvm`, `zoxide`, Flutter, and Android SDK.

## Install
1. Use the root `configure.sh` to symlink:
   ```bash
   cd ~/dotfiles
   ./configure.sh fish
   ```
2. Optionally run the root installer bootstrap to synchronize/update plugins:
   ```sh
   ./configure.sh --bootstrap fish
   ```

## Notes
- Existing `~/.config/fish` is backed up automatically by `configure.sh` (`.bak.<timestamp>`).
- To add more plugins, edit `fish_plugins` and run `fisher update` again.
- The Fish config does not require optional tools to exist; integrations are guarded by command/path checks.
- Bun completions are not sourced by default; generate them with `bun completions --shell fish > ~/.config/fish/completions/bun.fish`.
