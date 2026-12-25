# Fish configuration

This directory contains the Fish shell configuration linked to `~/.config/fish` by the repository's `configure.sh` script.

## What's included

- `config.fish` – prompt initialization, PATH entries, environment variables, aliases, and optional tool integrations.
- `fish_plugins` – Fisher plugin manifest.
- `conf.d/` – automatically loaded environment and tool configuration snippets.
- `functions/` – Fish functions, including the NVM/Fisher helpers and `venv`.
- `completions/` – command completions.

The configuration checks for optional commands and paths before enabling integrations, so tools such as Bun, fnm/NVM, zoxide, Flutter, and Android SDK do not all need to be installed.

## Setup

From the repository root:

```sh
./configure.sh --configure fish
```

To synchronize/update the plugins listed in `fish_plugins`:

```sh
./configure.sh --bootstrap fish
```

Bootstrap requires Fisher to be available and may access the network. It is not run automatically during normal configuration.

## Notes

- Existing `~/.config/fish` content is backed up by `configure.sh` before the symlink is created.
- Edit `fish_plugins` to change the plugin manifest, then run the bootstrap command.
- Fish universal variables are machine-specific runtime state and should not be committed. `fish/fish_variables` is excluded from Git.
- Bun completions can be generated locally with `bun completions --shell fish > ~/.config/fish/completions/bun.fish`.
