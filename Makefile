.DEFAULT_GOAL := help

.PHONY: help apps plugins-nvim check install install-dev configure noctalia-templates noctalia-greeter-configure bootstrap dry-run

help:
	@printf '%s\n' \
	  'Dotfiles commands:' \
	  '  make apps              List installable system applications' \
	  '  make plugins-nvim      List Neovim plugins from lazy-lock.json' \
	  '  make check             Check which dependencies are installed or missing' \
	  '  make install           Install missing Core dependencies' \
	  '  make install-dev       Install Core and Development dependencies' \
	  '  make configure         Link configs and reload Noctalia/Hyprland' \
	  '  make noctalia-templates Apply Noctalia application theme templates' \
	  '  make noctalia-greeter-configure Install Noctalia Greeter appearance (sudo)' \
	  '  make bootstrap         Sync Fish and Neovim plugins' \
	  '  make dry-run           Preview the default setup without changing the system'

apps:
	@awk 'BEGIN { FS = "[[:space:]]+" } \
	  FNR == 1 { section = (FILENAME == "dependencies/arch.core") ? "Core" : "Development"; printf "\n%s applications:\n", section } \
	  /^[[:space:]]*#/ || NF < 2 { next } \
	  { printf "  %-10s %s\n", $$1, $$2 }' \
	  dependencies/arch.core dependencies/arch.development
	@printf '\n%s\n' 'Use make check to inspect installation status.'

plugins-nvim:
	@python -c 'import json; p=json.load(open("nvim/lazy-lock.json")); print("Neovim plugins (lazy-lock.json):"); [print("  " + name) for name in sorted(p)]'

check:
	@./configure.sh --check

install:
	@./configure.sh --install-deps

install-dev:
	@./configure.sh --install-dev

configure:
	@./configure.sh --configure
	@if command -v noctalia >/dev/null 2>&1 && pgrep -x noctalia >/dev/null 2>&1; then \
		noctalia config validate "$${XDG_CONFIG_HOME:-$$HOME/.config}/noctalia/config.toml" && noctalia msg config-reload; \
	else \
		echo 'Skipping Noctalia validation/reload (Noctalia is not running).'; \
	fi
	@if command -v hyprctl >/dev/null 2>&1 && [ -n "$${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then \
		hyprctl reload; \
	else \
		echo 'Skipping Hyprland reload (not running in an active Hyprland session).'; \
	fi

noctalia-templates:
	@if ! command -v noctalia >/dev/null 2>&1; then \
		echo 'Noctalia CLI is unavailable.' >&2; exit 1; \
	fi
	@if ! noctalia msg status >/dev/null 2>&1; then \
		echo 'Noctalia is not running.' >&2; exit 1; \
	fi
	@noctalia msg templates-apply

noctalia-greeter-configure:
	@if ! id greeter >/dev/null 2>&1; then \
		echo 'Noctalia Greeter user is missing; install noctalia-greeter first.' >&2; exit 1; \
	fi
	@sudo install -D -o greeter -g greeter -m 644 noctalia-greeter/greeter.toml /var/lib/noctalia-greeter/greeter.toml
	@echo 'Installed Noctalia Greeter config. It will take effect at the next login screen; greetd was not restarted.'

bootstrap:
	@./configure.sh --bootstrap

dry-run:
	@./configure.sh --dry-run
