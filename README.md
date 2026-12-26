<div align="center">

# Dotfiles

**A reproducible Linux desktop and development environment.**

Personal configuration for Arch-based systems, managed with simple symlinks and a Makefile-based setup workflow.

[Quick start](#-quick-start) · [What's included](#-whats-included) · [Commands](#-setup-commands) · [Safety](#-safety--backups)

</div>

---

## Desktop preview

**26 December 2026**

| Desktop without terminal | Desktop with terminal |
|---|---|
| ![Desktop without terminal](docs/images/desktop-current-2026-12-26.png) | ![Desktop with terminal](docs/images/desktop-with-terminal-2026-12-26.png) |

<sub>Both captures · 1920 × 1080</sub>

## ✨ What's included

| Area | Configuration | Notes |
|---|---|---|
| **Window manager** | Hyprland | Modular Lua configuration, keybindings and per-device monitor settings |
| **Shell** | Fish | Interactive shell, aliases, functions and Fisher plugins |
| **Editor** | Neovim / LazyVim | Plugin configuration and lockfile |
| **Terminal** | Kitty | Main terminal configuration |
| **Prompt** | Starship | Shell prompt |
| **Desktop shell** | Noctalia | Config, GUI settings, wallpapers and Oxocarbon palette |

The repository is the source of truth for managed configuration. Use the Makefile targets to install dependencies and link configuration into the expected locations under `$HOME`.

## 🚀 Quick start

```sh
git clone https://github.com/arosyihuddin/dotfiles.git ~/dotfiles
cd ~/dotfiles

# Preview the setup first — no changes are made
make dry-run

# Install missing Core dependencies, then link configurations
make install
make configure

# Optional: synchronize Fish and Neovim plugins
make bootstrap
```

`make install` checks and offers to install missing Core packages. `make configure` backs up conflicting paths and links the repository configurations. Package installation requires confirmation.

> Development dependencies and plugin synchronization are opt-in; they are not run automatically.

## 🧩 Managed components

| Component | Source in this repo | Installed at |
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

### Desktop details

- **Hyprland:** configuration is split across `hypr/config/`; default application commands and device-specific monitor choices live in `variables.lua` and `monitors.lua`. Brave is the configured browser launcher (`brave-origin`, `Super + B`). XDG default-browser associations are managed separately and are not provisioned here.
- **Noctalia:** both hand-written `config.toml` and GUI-managed `settings.toml` are tracked. Two wallpapers and the Oxocarbon community palette are bundled. When Noctalia is running, setup applies its configured application theme templates for Kitty, Alacritty, btop, GTK and Qt.
- **Generated theme files:** Noctalia owns and regenerates these files, so they are intentionally not tracked. If Noctalia was not running during setup, start it and run `noctalia msg templates-apply`.
- **Machine-specific settings:** monitor connector names and lockscreen widget placement may need adjustment when moving to different display hardware.

## 🛠️ Setup commands

The root `Makefile` is the primary user-facing interface. Use `make help` to see the available targets.

| Command | Purpose |
|---|---|
| `make help` | Show available targets |
| `make apps` | List Core and Development packages |
| `make plugins-nvim` | List plugins in the Neovim lockfile |
| `make check` | Run dependency audit |
| `make install` | Offer Core package installation |
| `make install-dev` | Offer Core and Development package installation |
| `make configure` | Link all managed configurations |
| `make bootstrap` | Synchronize Fish and Neovim plugins |
| `make dry-run` | Preview the default setup |

The Makefile delegates setup work to `configure.sh`; run the Make targets rather than invoking the script directly. Supported configuration components are `fish`, `nvim`, `starship`, `kitty`, `hypr` and `noctalia`. Configuring Noctalia also links its GUI settings, wallpapers and palette. Existing conflicting paths are preserved as timestamped backups.

## 📦 Dependencies

Package manifests use the format `component package`:

- `dependencies/arch.core` — packages required by the base shell, terminal, editor setup, Hyprland session and configured shortcuts.
- `dependencies/arch.development` — development runtimes and tools; excluded from the default guided setup.

The installer targets **pacman**. Missing packages are installed with `pacman -S --needed` only after confirmation. HyprFM is handled separately through its upstream GitHub AppImage release and also requires confirmation. Brave's `brave-origin-bin` AUR package is intentionally outside this pacman-only installer.

### Runtime and plugins

- Node.js versions are managed with **fnm**, using `v24.22.0` as the default alias.
- Fish automatically switches Node.js versions for projects that provide `.nvmrc` or `.node-version`.
- Fish plugins are listed in `fish/fish_plugins` and synchronized through the explicit bootstrap action.
- Neovim plugins are synchronized with `Lazy! sync` through bootstrap.

Bootstrap can access the network and update plugin versions. Missing Fish or Neovim executables are reported and skipped.

## 🔒 Safety & backups

- Existing files, directories and conflicting symlinks at managed targets are moved to timestamped `.bak.*` paths before links are created.
- Existing matching symlinks are left untouched.
- Dry-run previews actions without creating directories, moving files, installing packages or running bootstrap commands.
- Normal setup does not delete backups.
- Package installation and HyprFM download require confirmation.

Review the preview before applying the setup to a machine with existing configuration.

## 🖥️ Portability & local data

Most configuration is portable, but a few settings depend on the machine:

- Noctalia monitor connector names and lockscreen widget placement may need adjustment for different displays.
- Wallpaper paths use the stable `~/.local/share/noctalia/wallpapers` location and are portable across usernames.
- `fish/fish_variables` is a local runtime file and is excluded from Git.
- Runtime state such as clipboard/notification history, usage counters, caches and downloaded community templates remains local.

Never commit credentials, tokens, private keys or other secrets.

## 🧰 Maintenance

After changing configuration, run the relevant checks from the repository root:

```sh
make check
git diff --check
git status --short
```

Use `make help` for the current command reference.

---

<div align="center">
<sub>Personal configuration · Arch-based Linux · Managed with Bash and symlinks</sub>
</div>
