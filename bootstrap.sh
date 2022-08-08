#!/usr/bin/env bash
#
# bootstrap.sh - one entry point that runs install.sh and then tells the
# operator what to do next. It installs no packages unless you pass --packages.
#
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)"

die() { printf '%s: error: %s\n' "$SCRIPT_NAME" "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Usage: bootstrap.sh [options]

Runs ./install.sh with the arguments you give it, then prints next steps.

Options:
  -n, --dry-run     Preview install.sh changes without touching anything.
  -u, --uninstall   Remove the symlinks install.sh created.
  -p, --packages    Also install the base package set (needs sudo).
      --prefix DIR  Install into DIR instead of $HOME.
  -h, --help        Show this help and exit.

Without --packages this script only creates symlinks; it never installs
software and never calls sudo.
EOF
}

detect_shell_name() {
  local shell_path="$1"
  printf '%s\n' "${shell_path##*/}"
}

