# Changelog

All notable changes to this repository are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and the project uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-11-30

### Added

- `install.sh`: idempotent symlink installer with `--dry-run`, `--uninstall`,
  `--packages` and `--prefix`; existing files are moved to
  `~/.dotfiles-backup/<timestamp>/` before being replaced.
- `bootstrap.sh`: runs the installer, then prints a next-steps checklist
  (login shell, tmux reload, SSH config, git identity). Installs no packages
  without `--packages`.
- bash configuration: history settings (`HISTCONTROL`, `HISTSIZE`,
  `HISTFILESIZE`), PATH handling, a prompt with git branch and last exit
  status, and a pure-bash incremental `Ctrl-R` history search.
- Shared shell helpers in `bash/bash_functions.sh`: `mkcd`, `gclean`, `serve`,
  `gsync`, `bak`.
- zsh configuration: prompt with a git branch, completion styles, guarded
  autosuggestions and syntax highlighting blocks.
- `git/gitconfig` with `st`, `co`, `br`, `lg`, `df` and `amend` aliases plus
  `pull.rebase false`, `init.defaultBranch main`, `core.pager` and
  `diff.algorithm histogram`.
- `vim/vimrc` and `tmux/tmux.conf` (prefix `C-a`, `|` and `-` splits,
  vi copy mode) with no plugin manager required.
- `bin/` helpers: `git-branch-clean`, `ports`, `note`, `backup-dir`, each with
  `--help`, argument validation and documented exit codes.
- `ssh/config.example` as a manual starting point (never symlinked).
- `Makefile` targets `install`, `dry-run`, `uninstall`, `lint`, `test`.
- `tests/run_tests.sh`: syntax checks, layout checks, dry-run assertions,
  install/uninstall behaviour, helper behaviour and a throwaway git repository
  exercise for `git-branch-clean`.

[1.0.0]: https://github.com/ShonjoyAZ/dotfiles/releases/tag/v1.0.0
