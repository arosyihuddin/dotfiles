# Fish configuration

This directory contains the Fish shell configuration linked to `~/.config/fish` by the repository's `configure.sh` script.

## What's included

- `config.fish` – prompt initialization, PATH entries, environment variables, aliases, and optional tool integrations.
- `fish_plugins` – Fisher plugin manifest.
- `conf.d/` – automatically loaded environment and tool configuration snippets.
- `functions/` – repository-owned Fish functions such as `venv`.
- `completions/` – repository-owned completions, including the generated Bun completion.

The configuration checks for optional commands and paths before enabling integrations, so tools such as Bun, fnm, zoxide, Flutter, and Android SDK do not all need to be installed.

## Setup

From the repository root:

```sh
./configure.sh --configure fish
```

To synchronize/update the plugins listed in `fish_plugins`:

```sh
./configure.sh --bootstrap fish
```

If Fisher is not already available, bootstrap loads its upstream function into the bootstrap shell, then runs `fisher update` using `fish_plugins`. This installs or updates Fisher and the plugins listed in the manifest; automatic bracket pairing is provided by the `fish-autopair` system package; the operation may access the network and is safe to repeat.

## Notes

- Existing `~/.config/fish` content is backed up by `configure.sh` before the symlink is created.
- `fish_plugins` is the source of truth for externally managed plugins. Node.js versions are managed by the system-installed `fnm`; Fish initializes its integration and selects the `default` alias on startup, while `.nvmrc` and `.node-version` files can override the version per project. Fisher owns the plugin files under its managed directories; do not copy those files into this repository. `fish-autopair` is installed as a system package to avoid duplicate system/Fisher copies.
- `configure.sh --configure fish` creates per-file symlinks for tracked Fish config files. It does not symlink the entire Fish directory, so Fisher can safely create and update runtime plugin files alongside them.
- `fish_variables` is copied once as a local seed, not symlinked: Fish updates this machine-local universal-variable state itself.
- Fish universal variables are machine-specific runtime state and should not be committed. `fish/fish_variables` is excluded from Git.
- Bun completions can be generated locally with `bun completions --shell fish > ~/.config/fish/completions/bun.fish`.
