# Dotfiles

Personal configurations managed from one repository and linked into XDG config paths.

## Quick setup

```sh
git clone <repo-url> ~/dotfiles
cd ~/dotfiles
./configure.sh
```

The guided setup audits dependencies, offers to install missing **Core** packages, then backs up conflicting configurations and creates symlinks. Package installation always requires explicit confirmation. Optional and Development packages are not installed by default.

## Components

| Component | Managed path |
|---|---|
| fish | `~/.config/fish` |
| nvim | `~/.config/nvim` |
| starship | `~/.config/starship.toml` |
| kitty | `~/.config/kitty/kitty.conf` |
| hypr | `~/.config/hypr` |

Kitty's other files, including Noctalia-generated themes in `~/.config/kitty/themes`, are left untouched. The repository's `kitty/kitty-themes` collection is not installed automatically. Hyprland's complete configuration is stored in `hypr/`; per-device application and monitor choices remain in `hypr/config/variables.lua` and `hypr/config/monitors.lua`.

## Commands

```sh
./configure.sh --check
./configure.sh --dry-run --install-deps --configure
./configure.sh --install-deps
./configure.sh --install-optional
./configure.sh --install-dev
./configure.sh --configure hypr kitty
./configure.sh --bootstrap fish nvim
./configure.sh --list
```

- `--install-deps` offers only missing Core packages.
- `--install-optional` offers Core plus Optional packages.
- `--install-dev` offers Core plus Development packages.
- Combining `--install-optional --install-dev` offers all three categories.
- Passing component names limits dependency checks, installs, and configuration to those components.

With no arguments, the installer runs the guided Core setup and configuration. Passing component names without an action configures only those components. Existing files, directories, and conflicting symlinks are moved to timestamped `.bak.*` paths before symlinks are activated. Matching symlinks are skipped. Dry-run does not create directories, move files, install packages, or run bootstrap commands.

## Dependency policy

- `dependencies/arch.core` contains packages needed for the configured shell, terminal, editor baseline, Hyprland session, and active shortcuts.
- `dependencies/arch.optional` contains optional integrations such as Steam and Gamescope. They are never installed by default.
- `dependencies/arch.development` contains language runtimes, compilers, and development tools. They are never installed by default.
- Neovim plugins and Mason-managed language tools are handled by the explicit `--bootstrap` action, not installed as system packages by these manifests.
- AI CLI tools registered in Sidekick are optional and intentionally not installed by this script.
- The installer currently supports `pacman`; other package managers are not guessed or silently substituted.
- Already-installed packages are skipped. Package installation uses `pacman -S --needed` and requires confirmation. HyprFM is the exception: it is installed from the upstream GitHub AppImage release because it is not in the official Arch repositories; this download also requires confirmation.

## Bootstrap behavior

`--bootstrap` explicitly runs `fisher update` when Fisher is already available and `Lazy! sync` when Neovim is installed. These commands can update plugin versions and access the network, so bootstrap is not run automatically by the default setup. The installer does not download or execute a bootstrap installer for either tool. Missing bootstrap tools are reported and skipped.

## Machine-specific settings and secrets

Keep credentials, tokens, private keys, and secrets out of Git. Fish universal variables are kept as a local runtime file at `fish/fish_variables` and excluded from Git because their PATH entries and settings are machine-specific. Review paths and hardware-specific values before reusing this configuration on another machine.
