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

next_steps() {
  local distro_id="$1" default_shell="$2" shell_name
  shell_name="$(detect_shell_name "$default_shell")"

  cat <<EOF

==> next steps

  1. Start a fresh login shell so the new files are picked up:
       exec "\$SHELL" -l
     A plain 'exec bash' also works if your login shell is bash.

  2. Make bash your login shell (nothing is changed automatically):
       chsh -s "\$(command -v bash)"

  3. Reload tmux configuration if a server is already running:
       tmux source-file ~/.tmux.conf

  4. Create an SSH client config from the shipped example:
       mkdir -p ~/.ssh && chmod 700 ~/.ssh
       cp "$DOTFILES_DIR/ssh/config.example" ~/.ssh/config
       chmod 600 ~/.ssh/config

  5. Review the git identity: no name or email is committed to this repo.
       git config --global user.name  "Your Name"
       git config --global user.email "you@example.com"

  Detected distro: ${distro_id}
  Login shell now: ${shell_name}

  Nothing was installed unless you passed --packages.
EOF
}

main() {
  local -a install_args=()
  local prefix=""

  while (( $# )); do
    case "$1" in
      -h|--help) usage; exit 0 ;;
      -n|--dry-run|-u|--uninstall|-p|--packages) install_args+=("$1") ;;
      --prefix)
        [[ $# -ge 2 ]] || { usage >&2; die "--prefix requires a directory"; }
        install_args+=("$1" "$2")
        prefix="$2"
        shift
        ;;
      --prefix=*) install_args+=("$1"); prefix="${1#*=}" ;;
      *) usage >&2; die "unknown argument: $1" ;;
    esac
    shift
  done

  [[ -x "$DOTFILES_DIR/install.sh" ]] || die "install.sh is missing or not executable in $DOTFILES_DIR"

  printf '==> running install.sh'
  (( ${#install_args[@]} )) && printf ' %s' "${install_args[@]}"
  printf '\n'

  "$DOTFILES_DIR/install.sh" "${install_args[@]}"

  local distro_id="unknown"
  if [[ -r /etc/os-release ]]; then
    distro_id="$(sed -n 's/^ID=//p' /etc/os-release | head -n 1 | tr -d '"')"
    distro_id="${distro_id:-unknown}"
  fi

  next_steps "$distro_id" "${SHELL:-/bin/sh}"
  [[ -n "$prefix" ]] && printf '\n  (installed into prefix: %s)\n' "$prefix"

  return 0
}

main "$@"
