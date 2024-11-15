SHELL := /bin/bash
.DEFAULT_GOAL := help

REPO_DIR := $(shell cd "$(dir $(lastword $(MAKEFILE_LIST)))" && pwd -P)
SHELL_SCRIPTS := install.sh bootstrap.sh bash/bashrc bash/bash_aliases bash/bash_functions.sh zsh/zshrc $(wildcard bin/*)

.PHONY: help install dry-run uninstall lint test check

help: ## show this help
	@printf 'dotfiles targets:\n'
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z_-]+:.*## / {printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

install: ## symlink the dotfiles into $$HOME (backs up anything it replaces)
	@$(REPO_DIR)/install.sh

dry-run: ## show what install would do, change nothing
	@$(REPO_DIR)/install.sh --dry-run

uninstall: ## remove the symlinks this repository created
	@$(REPO_DIR)/install.sh --uninstall

lint: ## syntax-check every shell script
	@set -e; for script in $(SHELL_SCRIPTS); do \
		printf 'bash -n %s\n' "$$script"; \
		bash -n "$(REPO_DIR)/$$script"; \
	done
	@printf 'lint: %d script(s) parsed cleanly\n' $(words $(SHELL_SCRIPTS))

test: ## run the self-test suite
	@$(REPO_DIR)/tests/run_tests.sh

check: lint test ## lint, then test
