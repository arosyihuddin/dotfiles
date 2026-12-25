.DEFAULT_GOAL := help

.PHONY: help apps plugins-nvim check install install-optional install-dev configure bootstrap dry-run

help:
	@printf '%s\n' \
	  'Dotfiles commands:' \
	  '  make apps              List installable system applications' \
	  '  make plugins-nvim      List Neovim plugins from lazy-lock.json' \
	  '  make check             Check which dependencies are installed or missing' \
	  '  make install           Install missing Core dependencies' \
	  '  make install-optional  Install Core and Optional dependencies' \
	  '  make install-dev       Install Core and Development dependencies' \
	  '  make configure         Link all dotfile configurations' \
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

install-optional:
	@./configure.sh --install-optional

install-dev:
	@./configure.sh --install-dev

configure:
	@./configure.sh --configure

bootstrap:
	@./configure.sh --bootstrap

dry-run:
	@./configure.sh --dry-run
