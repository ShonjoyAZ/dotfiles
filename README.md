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

## What's included

```
dotfiles/
├── install.sh              # idempotent symlink installer (--dry-run, --uninstall)
├── bootstrap.sh            # install.sh + "next steps" checklist
├── Makefile                # install / dry-run / uninstall / lint / test
├── bash/
│   ├── bashrc              # history, PATH, prompt, pure-bash Ctrl-R search
│   ├── bash_aliases        # git, listing, python, docker, system
│   └── bash_functions.sh   # mkcd, gclean, serve, gsync, bak
├── zsh/
│   ├── zshrc               # prompt, completion, guarded plugin blocks
│   └── zsh_plugins.txt     # informational plugin list
├── git/
│   ├── gitconfig           # aliases (st, co, br, lg, df, amend) and defaults
│   └── gitignore_global    # editor, build, venv and secret noise
├── vim/
│   └── vimrc               # no plugin manager required
├── tmux/
│   └── tmux.conf           # prefix C-a, | and - splits, vi copy mode
├── bin/
│   ├── git-branch-clean    # delete merged local branches
│   ├── ports               # listening TCP/UDP sockets
│   ├── note                # timestamped notes in ~/notes.md
│   └── backup-dir          # dated tar.gz snapshots
├── ssh/
│   └── config.example      # reference only, never linked
└── tests/
    └── run_tests.sh        # self-test suite
```

## Install

Clone the repository anywhere you like - the installer symlinks, it never copies:

```bash
git clone https://github.com/ShonjoyAZ/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./install.sh --dry-run   # look first
./install.sh             # then apply
```

`install.sh` writes this summary when it finishes:

```
$ ./install.sh
==> dotfiles installer
  repository: /home/shonjoy/.dotfiles
  prefix:     /home/shonjoy
  distro:     fedora
  mode:       apply

==> linking files
  backed up  /home/shonjoy/.bashrc -> /home/shonjoy/.dotfiles-backup/20261130-094512/.bashrc
  linked  /home/shonjoy/.bashrc -> /home/shonjoy/.dotfiles/bash/bashrc
  linked  /home/shonjoy/.bash_aliases -> /home/shonjoy/.dotfiles/bash/bash_aliases
  ...
  linked  /home/shonjoy/.local/bin/backup-dir -> /home/shonjoy/.dotfiles/bin/backup-dir

==> summary
  linked:     13
  backed up:  1
  backup dir: /home/shonjoy/.dotfiles-backup/20261130-094512
  ssh/config.example is a reference file; it is never linked automatically.
  open a new shell (or run 'exec bash -l') to pick up the new config
```

Then start a fresh shell:

```bash
exec "$SHELL" -l
```

`bootstrap.sh` does the same thing and prints the follow-up checklist (login shell, tmux reload, SSH config, git identity):

```bash
./bootstrap.sh              # links only, installs no packages
./bootstrap.sh --packages   # also installs git, curl, tmux, vim, jq, ...
```

Only `--packages` touches the package manager, and it uses `sudo` solely for that step. Nothing is installed implicitly.

### Other targets

```bash
make dry-run    # same as ./install.sh --dry-run
make install    # same as ./install.sh
make uninstall  # remove the symlinks
make lint       # bash -n on every shell script
make test       # run tests/run_tests.sh
```

## Uninstall

```bash
cd ~/.dotfiles
./install.sh --uninstall
```

That removes every symlink that resolves into this repository and reports anything it refuses to touch:

```
$ ./install.sh --uninstall
==> removing symlinks
  removed  /home/shonjoy/.bashrc
  removed  /home/shonjoy/.bash_aliases
  ...
==> summary
  removed:    13
  left alone: 0
  absent:     0
  your previous files, if any, live under /home/shonjoy/.dotfiles-backup/
  restore one with: mv <backup>/<file> /home/shonjoy/<file>
```

Backups are never deleted for you. If `~/.bashrc` was replaced during install, the original is at `~/.dotfiles-backup/<timestamp>/.bashrc` and can be restored with a single `mv`.

## Aliases and keybindings

| Alias / binding | Runs | Notes |
| --- | --- | --- |
| `gs` | `git status --short --branch` | compact status |
| `gaa` | `git add --all` | stage everything |
| `gcm "msg"` | `git commit -m` | commit with a message |
| `gl` | `git log --oneline --graph --decorate -20` | 20 most recent commits |
| `gd` / `gds` | `git diff` / `git diff --staged` | unstaged / staged |
| `gf` | `git fetch --all --prune --tags` | prune stale refs |
| `gpl` | `git pull --ff-only` | never creates merge commits |
| `gclean` | merged-branch cleanup | asks nothing, never touches `main` |
| `ll` / `la` / `lt` | `ls -lh` / `ls -lAh` / `ls -lAht` | `--group-directories-first` |
| `df` / `du` / `free` | human-readable disk and memory | |
| `py` / `venv` / `activate` | `python3`, `python3 -m venv .venv`, activate | |
| `tests` | `python3 -m unittest discover -s tests -t .` | |
| `dps` / `dpsa` / `di` | `docker ps` variants | table output |
| `dex` / `dlog` / `dprune` | `docker exec -it`, `logs -f`, `system prune` | |
| `ports` | `ss -tulpn` | or `bin/ports -t -p` |
| `top5`, `sysinfo`, `myip` | process, system and IP summaries | |
| `reload` | `exec "$SHELL" -l` | pick up config changes |
| `Ctrl-R` | pure-bash history search | `Enter` accepts, `Ctrl-R` cycles, `Esc` cancels |
| `Ctrl-R` (zsh) | `history-incremental-search-backward` | native zsh widget |
| `Up` / `Down` | history search by prefix | both shells |
| `Esc` then `v` (tmux copy mode) | begin selection | `y` copies and exits |

### Shell helpers

| Function | Example | What it does |
| --- | --- | --- |
| `mkcd` | `mkcd src/api` | `mkdir -p` and `cd` in one step |
| `gclean` | `gclean --force` | delete merged branches (or all with `--force`) |
| `serve` | `serve 8000 public/` | `python3 -m http.server` with validation |
| `gsync` | `gsync` | fetch + prune, then rebase on the upstream |
| `bak` | `bak nginx.conf` | copy to `nginx.conf.bak-YYYYmmdd-HHMMSS` |

### `bin/` scripts

| Command | Example | What it does |
| --- | --- | --- |
| `git-branch-clean` | `git-branch-clean --dry-run` | delete branches merged into the base branch |
| `ports` | `ports --tcp --process` | listening sockets, `ss` with a `netstat` fallback |
| `note` | `note -t deploy "rolled back api to 1.4.2"` | append a timestamped bullet to `~/notes.md` |
| `backup-dir` | `backup-dir -o /mnt/usb ~/projects` | dated `tar.gz` snapshot of a directory |

All four support `--help` and use documented exit codes: `0` success, `1` runtime failure, `2` bad usage.

## Customising

- Machine-specific shell tweaks go in `~/.bash_aliases.local` or straight into the repository copy of `bash/bash_aliases`, then `make install` again.
- Machine-specific git settings (identity, credentials) go in `~/.gitconfig.local`, which `git/gitconfig` includes when present.
- Credential helpers are deliberately commented out in `git/gitconfig`; enable exactly one on each machine.
- `ssh/config.example` is never linked. Copy it manually and trim it:

```bash
mkdir -p ~/.ssh && chmod 700 ~/.ssh
cp ssh/config.example ~/.ssh/config
chmod 600 ~/.ssh/config
```

## Requirements

- `bash` 4.4 or newer (arrays, `mapfile`, `read -n1`).
- `git`, `curl` and optionally `zsh`, `vim`, `tmux` - none of them are installed for you unless you pass `--packages`.
- Linux with `/etc/os-release`. Nothing here uses a macOS-only feature.

## Philosophy

A dotfile repository should be something you can run on a machine you have never seen, at three in the morning, without losing the config that was already there. So: every file is symlinked, never copied; every replacement is backed up under a timestamp; every action is reversible with one flag; every script validates its arguments and explains itself with `--help`. The configuration stays small enough to read in one sitting, has no plugin manager, and prefers a twenty-line pure-bash function over a dependency you have to install first.

## License

MIT - see [LICENSE](LICENSE). Copyright (c) 2026 Shonjoy.
