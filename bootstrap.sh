#!/usr/bin/env bash
#
# bootstrap.sh - one entry point that runs install.sh and then tells the
# operator what to do next. It installs no packages unless you pass --packages.
#
set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)"

die() { printf '%s: error: %s\n' "$SCRIPT_NAME" "$*" >&2; exit 1; }

