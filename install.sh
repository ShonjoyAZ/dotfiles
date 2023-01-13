#!/usr/bin/env bash
#
# install.sh - symlink this repository's dotfiles into a home directory.
#
# Safe defaults:
#   * never needs root (unless you explicitly ask for --packages)
#   * existing files are moved to <prefix>/.dotfiles-backup/<timestamp>/ first
#   * re-running is a no-op for links that already point at this repo
#
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)"

# Files that are copied? No: everything is symlinked, except ssh/config.example
# which is only a reference file and is never installed automatically.
readonly EXTRA_NOTE_SSH="ssh/config.example is a reference file; it is never linked automatically."

PREFIX="${DOTFILES_PREFIX:-$HOME}"
DRY_RUN=0
UNINSTALL=0
WITH_PACKAGES=0
BACKUP_DIR=""

linked=0
skipped=0
backed_up=0
removed=0
left_alone=0

info()  { printf '  %s\n' "$*"; }
step()  { printf '\n==> %s\n' "$*"; }
warn()  { printf '%s: warning: %s\n' "$SCRIPT_NAME" "$*" >&2; }
die()   { printf '%s: error: %s\n' "$SCRIPT_NAME" "$*" >&2; exit 1; }
usage_error() {
  printf '%s: error: %s\n\n' "$SCRIPT_NAME" "$*" >&2
  usage >&2
  exit 2
}

