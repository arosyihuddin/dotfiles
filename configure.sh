#!/bin/sh
set -eu

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
DOTFILES_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
CORE_MANIFEST="$DOTFILES_DIR/dependencies/arch.core"
DEVELOPMENT_MANIFEST="$DOTFILES_DIR/dependencies/arch.development"
COMPONENTS="fish nvim starship kitty hypr noctalia"
DRY_RUN=0
DO_CHECK=0
DO_INSTALL=0
DO_INSTALL_DEV=0
DO_CONFIGURE=0
DO_BOOTSTRAP=0
EXPLICIT_ACTION=0
SELECTED=""

usage() {
  cat <<'USAGE'
Usage: ./configure.sh [OPTIONS] [COMPONENT...]

Run without arguments for a guided setup (core packages and configs).
Package installation always requires confirmation. Plugin bootstrap is explicit.

Components: fish nvim starship kitty hypr noctalia

Actions:
  --check              Audit Core and Development dependencies
  --install-deps       Install missing Core packages (pacman + HyprFM AppImage)
  --install-dev        Also offer Development packages
  --configure          Back up existing configs and create symlinks
  --bootstrap          Sync Fish plugins and Neovim plugins
  --dry-run            Preview selected actions without changing the system
  --list               List components
  -h, --help           Show this help

Examples:
  ./configure.sh
  ./configure.sh --check
  ./configure.sh --install-deps
  ./configure.sh --install-dev
  ./configure.sh --configure hypr kitty
  ./configure.sh --dry-run --install-deps --configure
USAGE
}

component_source() {
  case "$1" in
    fish) printf '%s\n' "$DOTFILES_DIR/fish" ;;
    nvim) printf '%s\n' "$DOTFILES_DIR/nvim" ;;
    starship) printf '%s\n' "$DOTFILES_DIR/starship.toml" ;;
    kitty) printf '%s\n' "$DOTFILES_DIR/kitty/kitty.conf" ;;
    hypr) printf '%s\n' "$DOTFILES_DIR/hypr" ;;
    noctalia) printf '%s\n' "$DOTFILES_DIR/noctalia" ;;
    *) return 1 ;;
  esac
}

component_target() {
  case "$1" in
    fish) printf '%s\n' "$CONFIG_DIR/fish" ;;
    nvim) printf '%s\n' "$CONFIG_DIR/nvim" ;;
    starship) printf '%s\n' "$CONFIG_DIR/starship.toml" ;;
    kitty) printf '%s\n' "$CONFIG_DIR/kitty/kitty.conf" ;;
    hypr) printf '%s\n' "$CONFIG_DIR/hypr" ;;
    noctalia) printf '%s\n' "$CONFIG_DIR/noctalia" ;;
    *) return 1 ;;
  esac
}

contains_component() {
  case " $SELECTED " in *" $1 "*) return 0 ;; *) return 1 ;; esac
}

select_component() {
  case "$1" in
    all) SELECTED="$COMPONENTS" ;;
    fish|nvim|starship|kitty|hypr|noctalia)
      contains_component "$1" || SELECTED="${SELECTED}${SELECTED:+ }$1"
      ;;
    *) echo "Unknown component: $1" >&2; usage >&2; exit 1 ;;
  esac
}

confirm() {
  prompt=$1
  default=${2:-n}
  if [ "$default" = y ]; then suffix='[Y/n]'; else suffix='[y/N]'; fi
  printf '%s %s ' "$prompt" "$suffix" >&2
  if [ ! -t 0 ]; then
    echo >&2
    return 1
  fi
  IFS= read -r answer || answer=''
  case "$answer" in
    y|Y|yes|YES) return 0 ;;
    '' ) [ "$default" = y ] ;;
    *) return 1 ;;
  esac
}

hyprfm_is_installed() {
  command -v hyprfm >/dev/null 2>&1 || [ -x "$HOME/.local/bin/hyprfm" ]
}

manifest_packages() {
  manifest=$1
  [ -f "$manifest" ] || { echo "Missing manifest: $manifest" >&2; return 1; }
  while read -r component package rest; do
    case "${component:-}" in ''|'#'*) continue ;; esac
    [ -z "${rest:-}" ] || { echo "Invalid manifest line: $component $package $rest" >&2; return 1; }
    contains_component "$component" || continue
    if [ "$package" = hyprfm ]; then
      if hyprfm_is_installed; then
        printf '  [installed] %-18s (%s)\n' "$package" "$component"
      else
        printf '  [missing]   %-18s (%s)\n' "$package" "$component"
      fi
    elif pacman -Qq "$package" >/dev/null 2>&1; then
      printf '  [installed] %-18s (%s)\n' "$package" "$component"
    else
      printf '  [missing]   %-18s (%s)\n' "$package" "$component"
    fi
  done < "$manifest"
}

check_dependencies() {
  command -v pacman >/dev/null 2>&1 || { echo 'This dependency installer currently supports pacman only.' >&2; return 1; }
  echo 'Core packages:'
  manifest_packages "$CORE_MANIFEST"
  echo 'Development packages:'
  manifest_packages "$DEVELOPMENT_MANIFEST"
}

install_hyprfm_appimage() {
  contains_component hypr || return 0
  if hyprfm_is_installed; then
    echo "HyprFM already available: $HOME/.local/bin/hyprfm"
    return 0
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    echo '  dry-run: download latest HyprFM AppImage to ~/.local/opt/hyprfm and register desktop entry'
    return 0
  fi
  command -v curl >/dev/null 2>&1 || { echo 'curl is required to install HyprFM AppImage.' >&2; return 1; }
  if ! confirm 'Install HyprFM from the upstream GitHub AppImage release?' n; then
    echo 'Skipped HyprFM installation.'
    return 0
  fi

  app_dir="$HOME/.local/opt/hyprfm"
  bin_dir="$HOME/.local/bin"
  desktop_dir="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
  mkdir -p "$app_dir" "$bin_dir" "$desktop_dir"
  release_url='https://api.github.com/repos/soyeb-jim285/hyprfm/releases/latest'
  download_url=$(curl -fsSL "$release_url" | grep -o 'https://[^" ]*x86_64\.AppImage' | head -n 1)
  [ -n "$download_url" ] || { echo 'Could not find the latest HyprFM x86_64 AppImage release.' >&2; return 1; }
  app_name=${download_url##*/}
  temp_file="$app_dir/.${app_name}.download.$$"
  if ! curl -fL --retry 2 "$download_url" -o "$temp_file"; then
    rm -f "$temp_file"
    return 1
  fi
  chmod 755 "$temp_file"
  mv -f "$temp_file" "$app_dir/$app_name"
  ln -sfn "$app_dir/$app_name" "$bin_dir/hyprfm"
  cat > "$desktop_dir/hyprfm.desktop" <<DESKTOP
[Desktop Entry]
Name=HyprFM
Comment=File manager for Hyprland
Exec=$HOME/.local/bin/hyprfm %U
Icon=system-file-manager
Terminal=false
Type=Application
Categories=System;FileManager;
MimeType=inode/directory;
StartupWMClass=hyprfm
DESKTOP
  if command -v xdg-mime >/dev/null 2>&1; then
    xdg-mime default hyprfm.desktop inode/directory || true
  fi
  echo "Installed HyprFM: $bin_dir/hyprfm"
}

install_manifest() {
  manifest=$1
  label=$2
  MISSING_PACKAGES=''
  while read -r component package rest; do
    case "${component:-}" in ''|'#'*) continue ;; esac
    [ -z "${rest:-}" ] || { echo "Invalid manifest line: $component $package $rest" >&2; return 1; }
    contains_component "$component" || continue
    [ "$package" != hyprfm ] || continue
    if ! pacman -Qq "$package" >/dev/null 2>&1; then
      MISSING_PACKAGES="${MISSING_PACKAGES}${MISSING_PACKAGES:+ }$package"
    fi
  done < "$manifest"
  [ -n "$MISSING_PACKAGES" ] || { echo "No missing $label packages."; return 0; }

  # De-duplicate package names while preserving their first occurrence.
  unique_packages=''
  for package in $MISSING_PACKAGES; do
    case " $unique_packages " in *" $package "*) ;; *) unique_packages="${unique_packages}${unique_packages:+ }$package" ;; esac
  done
  MISSING_PACKAGES=$unique_packages

  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  dry-run: pacman -S --needed $MISSING_PACKAGES"
    return 0
  fi
  if [ "$(id -u)" -ne 0 ] && ! command -v sudo >/dev/null 2>&1; then
    echo 'sudo is required to install packages as a non-root user.' >&2
    return 1
  fi
  if ! confirm "Install missing $label packages: $MISSING_PACKAGES?" n; then
    echo "Skipped $label package installation."
    return 0
  fi
  if [ "$(id -u)" -eq 0 ]; then
    pacman -S --needed $MISSING_PACKAGES
  else
    sudo pacman -S --needed $MISSING_PACKAGES
  fi
}

validate_sources() {
  for name in $SELECTED; do
    src=$(component_source "$name")
    [ -e "$src" ] || { echo "Missing source for $name: $src" >&2; return 1; }
  done
}

backup_existing() {
  target=$1
  [ -e "$target" ] || [ -L "$target" ] || return 0
  stamp=$(date +%Y%m%d-%H%M%S)
  backup="${target}.bak.${stamp}"
  n=1
  while [ -e "$backup" ] || [ -L "$backup" ]; do
    backup="${target}.bak.${stamp}.${n}"
    n=$((n + 1))
  done
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  backup: $target -> $backup"
  else
    mv -- "$target" "$backup"
    echo "  backup: $backup"
  fi
}

link_fish_component() {
  src=$(component_source fish)
  target=$(component_target fish)
  resolved_src=$(readlink -f "$src")

  if [ -L "$target" ] && [ "$(readlink -f "$target" 2>/dev/null || true)" = "$resolved_src" ]; then
    echo "→ fish: replacing directory symlink with managed per-file links"
    backup_existing "$target"
  elif [ -e "$target" ] && [ ! -d "$target" ]; then
    echo "Fish target is not a directory: $target" >&2
    return 1
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  mkdir: $target and managed config subdirectories"
    find "$src" -type f ! -name README.md ! -name fish_variables -print | while IFS= read -r source_file; do
      relative=${source_file#"$src"/}
      printf '  link: %s -> %s/%s\n' "$source_file" "$target" "$relative"
    done
    return 0
  fi

  mkdir -p "$target"

  # fish_variables contains machine-local universal variables. Seed a new
  # config once, but let Fish manage the live copy instead of symlinking it.
  if [ -f "$src/fish_variables" ] && [ ! -e "$target/fish_variables" ]; then
    cp -p "$src/fish_variables" "$target/fish_variables"
    echo "  copied local universal-variable defaults"
  fi

  find "$src" -type f ! -name README.md ! -name fish_variables -print | while IFS= read -r source_file; do
    relative=${source_file#"$src"/}
    destination="$target/$relative"
    mkdir -p "$(dirname "$destination")"

    if [ -L "$destination" ] && [ "$(readlink -f "$destination" 2>/dev/null || true)" = "$(readlink -f "$source_file")" ]; then
      continue
    fi

    if [ -e "$destination" ] || [ -L "$destination" ]; then
      stamp=$(date +%Y%m%d-%H%M%S)
      backup="$destination.bak.$stamp"
      n=1
      while [ -e "$backup" ] || [ -L "$backup" ]; do
        backup="$destination.bak.$stamp.$n"
        n=$((n + 1))
      done
      mv -- "$destination" "$backup"
      echo "  backup: $backup"
    fi

    ln -s -- "$source_file" "$destination"
    echo "  linked: $relative"
  done
}

link_component() {
  name=$1
  if [ "$name" = fish ]; then
    link_fish_component
    return $?
  fi
  src=$(component_source "$name")
  target=$(component_target "$name")
  resolved_src=$(readlink -f "$src")

  if [ -L "$target" ] && [ "$(readlink -f "$target" 2>/dev/null || true)" = "$resolved_src" ]; then
    echo "✓ $name already linked"
    return 0
  fi

  echo "→ $name"
  if [ "$DRY_RUN" -eq 1 ]; then
    [ -d "$(dirname "$target")" ] || echo "  mkdir: $(dirname "$target")"
    backup_existing "$target"
    echo "  link: $src -> $target"
    return 0
  fi

  mkdir -p "$(dirname "$target")"
  backup_existing "$target"
  temp_link="${target}.dotfiles-link.$$"
  rm -f -- "$temp_link"
  if ! ln -s -- "$src" "$temp_link"; then
    echo "Failed to create temporary symlink for $name" >&2
    return 1
  fi
  if ! mv -T -- "$temp_link" "$target"; then
    rm -f -- "$temp_link"
    echo "Failed to activate symlink for $name; any backup was preserved." >&2
    return 1
  fi
  echo "  linked"
}

link_managed_path() {
  source=$1
  target=$2
  [ -e "$source" ] || { echo "Missing Noctalia managed source: $source" >&2; return 1; }

  if [ -L "$target" ] && [ "$(readlink -f "$target" 2>/dev/null || true)" = "$(readlink -f "$source")" ]; then
    echo "  ✓ already linked: $target"
    return 0
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    [ -d "$(dirname "$target")" ] || echo "  mkdir: $(dirname "$target")"
    backup_existing "$target"
    echo "  link: $source -> $target"
    return 0
  fi

  mkdir -p "$(dirname "$target")"
  backup_existing "$target"
  temp_link="${target}.dotfiles-link.$$"
  rm -f -- "$temp_link"
  ln -s -- "$source" "$temp_link"
  if ! mv -T -- "$temp_link" "$target"; then
    rm -f -- "$temp_link"
    echo "Failed to activate managed Noctalia link: $target" >&2
    return 1
  fi
  echo "  linked: $target"
}

link_noctalia_assets() {
  echo "→ noctalia: linking GUI settings and shared assets"
  link_managed_path "$DOTFILES_DIR/noctalia/settings.toml" "$HOME/.local/state/noctalia/settings.toml"
  link_managed_path "$DOTFILES_DIR/noctalia/wallpapers" "$HOME/.local/share/noctalia/wallpapers"
  link_managed_path "$DOTFILES_DIR/noctalia/palettes/Oxocarbon.json" "$HOME/.local/state/noctalia/community-palettes/Oxocarbon.json"
}

apply_noctalia_templates() {
  if [ "$DRY_RUN" -eq 1 ]; then
    echo '  dry-run: apply Noctalia theme templates if its running instance is available'
    return 0
  fi

  if ! command -v noctalia >/dev/null 2>&1; then
    echo '  Noctalia CLI is unavailable; theme templates were not applied.'
    return 0
  fi

  if noctalia msg status >/dev/null 2>&1; then
    echo '→ noctalia: applying configured application theme templates'
    noctalia msg templates-apply
  else
    echo '  Noctalia is not running; start it and run: noctalia msg templates-apply'
  fi
}

configure_components() {
  validate_sources
  for name in $SELECTED; do
    link_component "$name"
    [ "$name" != noctalia ] || link_noctalia_assets
  done
  contains_component noctalia && apply_noctalia_templates
}

bootstrap_components() {
  contains_component fish && {
    if ! command -v fish >/dev/null 2>&1; then
      echo '  Fish: fish is not installed; plugin sync skipped.'
    elif [ ! -f "$DOTFILES_DIR/fish/fish_plugins" ]; then
      echo "  Fish: plugin manifest is missing: $DOTFILES_DIR/fish/fish_plugins" >&2
      return 1
    elif [ "$DRY_RUN" -eq 1 ]; then
      echo '  dry-run: bootstrap Fisher if needed, then run fisher update from fish_plugins'
    else
      if ! command -v curl >/dev/null 2>&1; then
        echo '  Fish: curl is required to bootstrap Fisher.' >&2
        return 1
      fi
      fish -c '
        if not functions -q fisher
          command curl -q --silent --show-error --fail --location \
            --retry 3 --connect-timeout 10 --max-time 60 \
            https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source
          or begin
            echo "Fish: failed to download or load Fisher." >&2
            exit 1
          end
        end
        fisher update
      '
    fi
  }
  contains_component nvim && {
    if command -v nvim >/dev/null 2>&1; then
      if [ "$DRY_RUN" -eq 1 ]; then
        echo '  dry-run: nvim --headless "+Lazy! sync" +qa'
      else
        nvim --headless '+Lazy! sync' +qa
      fi
    else
      echo '  Neovim: nvim is not installed; plugin sync skipped.'
    fi
  }
  return 0
}

main() {
  [ -f "$CORE_MANIFEST" ] && [ -f "$DEVELOPMENT_MANIFEST" ] || { echo 'Dependency manifests are missing.' >&2; exit 1; }

  if [ "$#" -eq 0 ]; then
    DO_CHECK=1
    DO_INSTALL=1
    DO_CONFIGURE=1
    SELECTED=$COMPONENTS
  else
    while [ "$#" -gt 0 ]; do
      case "$1" in
        -h|--help) usage; exit 0 ;;
        --list) printf '%s\n' $COMPONENTS; exit 0 ;;
        --check) DO_CHECK=1; EXPLICIT_ACTION=1 ;;
        --install-deps) DO_INSTALL=1; EXPLICIT_ACTION=1 ;;
        --install-dev) DO_INSTALL=1; DO_INSTALL_DEV=1; EXPLICIT_ACTION=1 ;;
        --configure) DO_CONFIGURE=1; EXPLICIT_ACTION=1 ;;
        --bootstrap) DO_BOOTSTRAP=1; EXPLICIT_ACTION=1 ;;
        --dry-run) DRY_RUN=1 ;;
        all|fish|nvim|starship|kitty|hypr|noctalia) select_component "$1" ;;
        *) echo "Unknown option or component: $1" >&2; usage >&2; exit 1 ;;
      esac
      shift
    done
    if [ "$EXPLICIT_ACTION" -eq 0 ]; then
      DO_CONFIGURE=1
    fi
    [ -n "$SELECTED" ] || SELECTED=$COMPONENTS
  fi

  [ "$DRY_RUN" -eq 0 ] || echo 'Dry run: no changes will be made.'
  if [ "$DO_CHECK" -eq 1 ] || [ "$DO_INSTALL" -eq 1 ]; then
    check_dependencies
  fi
  if [ "$DO_INSTALL" -eq 1 ]; then
    install_manifest "$CORE_MANIFEST" Core
    install_hyprfm_appimage
    if [ "$DO_INSTALL_DEV" -eq 1 ]; then
      install_manifest "$DEVELOPMENT_MANIFEST" Development
    fi
  fi
  if [ "$DO_CONFIGURE" -eq 1 ]; then
    configure_components
    if contains_component kitty && grep -q 'include themes/noctalia.conf' "$DOTFILES_DIR/kitty/kitty.conf" && [ ! -f "$CONFIG_DIR/kitty/themes/noctalia.conf" ]; then
      echo 'Warning: Kitty Noctalia theme is not present yet; launch Noctalia and apply its Kitty theme integration.'
    fi
  fi
  if [ "$DO_BOOTSTRAP" -eq 1 ]; then
    bootstrap_components
  fi
  echo 'Done.'
}

main "$@"
