# shellcheck shell=bash
#
# ~/.bash_functions.sh - shell helpers, sourced from ~/.bashrc.
# Every function validates its arguments and works with `set -euo pipefail`.

# mkcd <dir> : create a directory (with parents) and cd into it.
mkcd() {
  if (( $# != 1 )) || [[ -z "$1" ]]; then
    printf 'usage: mkcd <directory>\n' >&2
    return 2
  fi
  mkdir -p -- "$1" && cd -- "$1" || return 1
  printf 'now in %s\n' "$PWD"
}

# gclean [--force] : delete local branches already merged into the base branch.
