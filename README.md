# Dotfiles

Personal Linux desktop and development environment configuration for Arch-based systems. The repository is the source of truth for managed configuration files; `configure.sh` creates the symlinks under `$HOME`.

## Quick start

```sh
git clone <repo-url> ~/dotfiles
cd ~/dotfiles
./configure.sh
```

The guided setup checks dependencies, offers to install missing Core packages, then backs up conflicting configuration paths and links the repository files. Package installation always asks for confirmation. Development packages and plugin synchronization are not run automatically.

For a preview before making changes:

```sh
./configure.sh --dry-run --install-deps --configure
```

## Managed components

| Component | Repository path | Target |
|---|---|---|
| Fish | `fish/` | `~/.config/fish` |
| Neovim | `nvim/` | `~/.config/nvim` |
| Starship | `starship.toml` | `~/.config/starship.toml` |
| Kitty | `kitty/kitty.conf` | `~/.config/kitty/kitty.conf` |
| Hyprland | `hypr/` | `~/.config/hypr` |
| Noctalia config | `noctalia/` | `~/.config/noctalia` |
| Noctalia GUI settings | `noctalia/settings.toml` | `~/.local/state/noctalia/settings.toml` |
| Noctalia wallpapers | `noctalia/wallpapers/` | `~/.local/share/noctalia/wallpapers` |
| Noctalia palette | `noctalia/palettes/Oxocarbon.json` | `~/.local/state/noctalia/community-palettes/Oxocarbon.json` |

Hyprland's configuration is split into files under `hypr/config/`. Default application commands and per-device monitor choices are kept in `variables.lua` and `monitors.lua`. The browser launcher is `brave-origin` and is bound to `Super + B`. The system-wide default for links opened by other applications is controlled separately by XDG MIME associations; those user-level associations are not currently provisioned by this repository.

Kitty's main configuration is managed, but other files in `~/.config/kitty` are left untouched. The repository's `kitty/kitty-themes/` collection is not installed automatically. Noctalia configuration is managed from `noctalia/`. Both the hand-written `config.toml` and GUI-managed `settings.toml` are tracked; the installer links the latter into `~/.local/state/noctalia`. The two bundled wallpapers live in `noctalia/wallpapers/` and are linked into Noctalia’s shared data directory. The Oxocarbon community palette is bundled and linked into Noctalia state. When Noctalia is running, `configure.sh` also applies its configured application theme templates (Kitty, Alacritty, btop, GTK, and Qt); if it is not running, start it and run `noctalia msg templates-apply`. Generated application theme files are intentionally not tracked because Noctalia owns and regenerates them. Ephemeral state such as clipboard history, notification history, usage counters, caches, and downloaded community templates remains local.

## Setup commands

`configure.sh` is the primary setup interface:

```sh
./configure.sh                         # guided Core setup and configuration
./configure.sh --help                  # show options
./configure.sh --list                  # list supported components
./configure.sh --check                 # audit Core and Development dependencies
./configure.sh --install-deps          # install missing Core dependencies
./configure.sh --install-dev           # offer Core and Development dependencies
./configure.sh --configure             # back up conflicts and link all components
./configure.sh --configure hypr kitty  # link selected components only
./configure.sh --bootstrap             # sync Fish and Neovim plugins
./configure.sh --dry-run --install-deps --configure
```

Supported components: `fish`, `nvim`, `starship`, `kitty`, `hypr`, and `noctalia`. Passing component names limits the selected action to those components. Configuring `noctalia` also links its GUI-managed settings, bundled wallpapers, and Oxocarbon palette while preserving conflicting local paths as timestamped backups.

### Makefile shortcuts

The root `Makefile` is an optional convenience interface. It is **not invoked automatically** by `configure.sh`, the shell, or the desktop session. Run these commands manually from the repository root:

| Command | Action |
|---|---|
| `make` / `make help` | Show available targets |
| `make apps` | List packages in the Core and Development manifests |
| `make plugins-nvim` | List plugins recorded in `nvim/lazy-lock.json` |
| `make check` | Run the dependency audit |
| `make install` | Offer installation of missing Core dependencies |
| `make install-dev` | Offer installation of Core and Development dependencies |
| `make configure` | Link all managed configurations |
| `make bootstrap` | Synchronize Fish and Neovim plugins |
| `make dry-run` | Preview the default setup |

The Makefile delegates setup operations to `configure.sh`; it does not implement a separate installer.

## Dependencies

Package manifests use the format `component package`:

- `dependencies/arch.core` lists packages required by the base shell, terminal, editor setup, Hyprland session, and configured shortcuts.
- `dependencies/arch.development` lists development runtimes and tools. These are not installed by the default guided setup.

The installer currently targets `pacman`. Installed packages are skipped; missing packages are installed with `pacman -S --needed` after confirmation. HyprFM is handled separately through its upstream GitHub AppImage release because it is not available in the official Arch repositories; downloading it also requires confirmation. Brave is the configured Hyprland browser (`brave-origin`), but its `brave-origin-bin` AUR package is intentionally managed outside this pacman-only installer. Firefox is not a Core dependency. The installer does not silently substitute another package manager or install packages from an AUR helper.

Neovim plugins and Fish plugins are separate from system packages. They are synchronized only through the explicit bootstrap action. For Fish, tracked configuration files are linked individually so Fisher can manage generated plugin files in `~/.config/fish`. Bootstrap installs Fisher when it is missing, then runs `fisher update` from `fish/fish_plugins`; Node.js versions are managed by `fnm` (default alias `v24.22.0`) with automatic per-project switching via `.nvmrc` and `.node-version`; auto-pairing is provided by the `fish-autopair` system dependency. For Neovim it runs `Lazy! sync`. These operations can access the network and update plugin versions; missing Fish or Neovim executables are reported and skipped.

## Backups and safety

- Existing files, directories, or conflicting symlinks at managed targets are moved to timestamped `.bak.*` paths before links are created.
- Existing matching symlinks are left in place.
- Dry-run previews selected actions without creating directories, moving files, installing packages, or running bootstrap commands.
- The installer does not delete backups as part of normal setup.

Review the planned actions before running setup on a machine with existing configuration.

## Machine-specific data

Some values remain machine-specific even when tracked. In Noctalia, monitor connector names and lockscreen widget placement may need adjustment when the display hardware or resolution differs. The wallpaper files and GUI settings are portable; the wallpaper paths use the stable `~/.local/share/noctalia/wallpapers` link. Review hardware-specific settings before reusing the repository on another machine. `fish/fish_variables` is a local runtime file and is excluded from Git. Keep credentials, tokens, private keys, and other secrets out of the repository.

## Repository maintenance

Edit the files in this repository, then run the relevant checks before committing:

```sh
./configure.sh --check
git diff --check
git status --short
```

Use `./configure.sh --help` and `make help` for the current command reference.
