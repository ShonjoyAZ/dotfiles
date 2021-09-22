# dotfiles

A small, dependency-free set of dotfiles for a Linux development machine: bash, zsh, git, vim, tmux and four shell helpers, all installed by one idempotent script.

[![platform](https://img.shields.io/badge/platform-linux-1793d1?logo=linux&logoColor=white)](https://github.com/ShonjoyAZ/dotfiles)
[![shell](https://img.shields.io/badge/shell-bash%205%20%7C%20zsh-4eaa25?logo=gnubash&logoColor=white)](https://github.com/ShonjoyAZ/dotfiles)
[![install](https://img.shields.io/badge/install-no%20root%20required-success)](https://github.com/ShonjoyAZ/dotfiles)
[![lint](https://img.shields.io/badge/lint-bash%20-n-brightgreen)](https://github.com/ShonjoyAZ/dotfiles)

## Features

- **Idempotent installer** - `install.sh` symlinks files, backs up anything it replaces into `~/.dotfiles-backup/<timestamp>/`, and is safe to re-run. No root, ever (unless you explicitly ask for `--packages`).
- **Reversible** - `./install.sh --uninstall` removes only the symlinks that point back into this repository, then leaves everything else alone.
- **Dry run first** - `./install.sh --dry-run` prints the exact source and destination of every link and changes nothing.
- **Distro aware** - reads `/etc/os-release` and knows the package manager for Fedora/RHEL, Debian/Ubuntu, Arch, openSUSE and Alpine.
- **Pure-bash `Ctrl-R`** - incremental reverse history search with no `fzf`, no external binary, nothing to install.
- **Prompt that tells the truth** - timestamp, `user@host`, path, git branch with a `*` when dirty, and the exit status of the last command when it failed.
- **Helpers that validate** - `bin/git-branch-clean`, `bin/ports`, `bin/note` and `bin/backup-dir` all support `--help` and reject bad input with a documented exit code.
- **Tested without shellcheck** - `tests/run_tests.sh` runs `bash -n` over every script and exercises the installer against a throwaway prefix in `mktemp -d`.

