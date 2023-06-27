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

usage() {
  cat <<'EOF'
Usage: install.sh [options]

Symlink the dotfiles in this repository into your home directory.

Options:
  -n, --dry-run        Show what would happen, change nothing.
  -u, --uninstall      Remove the symlinks that this repository created.
  -p, --packages       Install the base package set for the detected distro.
      --prefix DIR     Install into DIR instead of $HOME (also $DOTFILES_PREFIX).
  -h, --help           Show this help and exit.

Examples:
  ./install.sh --dry-run
  ./install.sh
  ./install.sh --uninstall
  DOTFILES_PREFIX=/tmp/sandbox ./install.sh --dry-run

Exit status: 0 on success, 1 on error, 2 on bad usage.
EOF
}

# ---------------------------------------------------------------------------
# environment detection
# ---------------------------------------------------------------------------

# Prints "<id> <id_like>" from /etc/os-release, or "unknown " when unavailable.
detect_distro() {
  local id="" like=""
  if [[ -r /etc/os-release ]]; then
    id="$(sed -n 's/^ID=//p' /etc/os-release | head -n 1 | tr -d '"')"
    like="$(sed -n 's/^ID_LIKE=//p' /etc/os-release | head -n 1 | tr -d '"')"
  fi
  printf '%s %s\n' "${id:-unknown}" "$like"
}

# Maps a distro id to the package manager used by its family.
package_manager_for() {
  local id="$1" like="$2"
  case " $id $like " in
    *" fedora "*|*" rhel "*|*" centos "*|*" rocky "*|*" almalinux "*) printf 'dnf\n' ;;
    *" debian "*|*" ubuntu "*|*" linuxmint "*|*" pop "*)                printf 'apt-get\n' ;;
    *" arch "*|*" manjaro "*|*" endeavouros "*)                          printf 'pacman\n' ;;
    *" opensuse "*|*" suse "*|*" sles "*)                                printf 'zypper\n' ;;
    *" alpine "*)                                                        printf 'apk\n' ;;
    *)
      local candidate
      for candidate in dnf apt-get pacman zypper apk; do
        if command -v "$candidate" >/dev/null 2>&1; then
          printf '%s\n' "$candidate"
          return 0
        fi
      done
      printf 'unknown\n'
      ;;
  esac
}

# ---------------------------------------------------------------------------
# the link table
# ---------------------------------------------------------------------------

# Emits "source-relative-to-repo destination-relative-to-prefix" pairs.
link_pairs() {
  cat <<'PAIRS'
bash/bashrc .bashrc
bash/bash_aliases .bash_aliases
bash/bash_functions.sh .bash_functions.sh
zsh/zshrc .zshrc
zsh/zsh_plugins.txt .zsh_plugins.txt
git/gitconfig .gitconfig
git/gitignore_global .gitignore_global
vim/vimrc .vimrc
tmux/tmux.conf .tmux.conf
PAIRS

  local script
  for script in "$DOTFILES_DIR"/bin/*; do
    [[ -f "$script" ]] || continue
    printf 'bin/%s .local/bin/%s\n' "${script##*/}" "${script##*/}"
  done
}

# ---------------------------------------------------------------------------
# backups
# ---------------------------------------------------------------------------

# Sets BACKUP_DIR to a fresh timestamped directory (created lazily, once).
ensure_backup_dir() {
  [[ -n "$BACKUP_DIR" ]] && return 0

  local stamp counter=1 candidate
  stamp="$(date +%Y%m%d-%H%M%S)"
  candidate="$PREFIX/.dotfiles-backup/$stamp"
  while [[ -e "$candidate" ]]; do
    candidate="$PREFIX/.dotfiles-backup/$stamp-$counter"
    counter=$((counter + 1))
  done

  mkdir -p -- "$candidate"
  BACKUP_DIR="$candidate"
}

# ---------------------------------------------------------------------------
# install / uninstall
# ---------------------------------------------------------------------------

install_links() {
  local src dest src_path dest_path target backup_path

  while read -r src dest; do
    src_path="$DOTFILES_DIR/$src"
    dest_path="$PREFIX/$dest"

    if [[ ! -f "$src_path" ]]; then
      warn "missing source file: $src"
      continue
    fi

    if [[ -L "$dest_path" ]]; then
      target="$(readlink -f -- "$dest_path" 2>/dev/null || true)"
      if [[ "$target" == "$(readlink -f -- "$src_path")" ]]; then
        info "already linked  $dest_path"
        linked=$((linked + 1))
        continue
      fi
    fi

    if (( DRY_RUN )); then
      if [[ -e "$dest_path" || -L "$dest_path" ]]; then
        info "[dry-run] move to backup, then link  $dest_path -> $src_path"
      else
        info "[dry-run] link  $dest_path -> $src_path"
      fi
      linked=$((linked + 1))
      continue
    fi

    mkdir -p -- "$(dirname -- "$dest_path")"

    if [[ -e "$dest_path" || -L "$dest_path" ]]; then
      ensure_backup_dir
      backup_path="$BACKUP_DIR/$dest"
      mkdir -p -- "$(dirname -- "$backup_path")"
      mv -- "$dest_path" "$backup_path"
      info "backed up  $dest_path -> $backup_path"
      backed_up=$((backed_up + 1))
    fi

    ln -sfn -- "$src_path" "$dest_path"
    info "linked  $dest_path -> $src_path"
    linked=$((linked + 1))
  done < <(link_pairs)
}

uninstall_links() {
  local src dest dest_path target

  while read -r src dest; do
    dest_path="$PREFIX/$dest"

    if [[ -L "$dest_path" ]]; then
      target="$(readlink -f -- "$dest_path" 2>/dev/null || true)"
      case "$target" in
        "$DOTFILES_DIR"/*)
          if (( DRY_RUN )); then
            info "[dry-run] remove  $dest_path"
          else
            rm -f -- "$dest_path"
            info "removed  $dest_path"
          fi
          removed=$((removed + 1))
          ;;
        *)
          warn "left $dest_path in place (points outside this repo: ${target:-dangling})"
          left_alone=$((left_alone + 1))
          ;;
      esac
    elif [[ -e "$dest_path" ]]; then
      warn "left $dest_path in place (not a symlink)"
      left_alone=$((left_alone + 1))
    else
      skipped=$((skipped + 1))
    fi
  done < <(link_pairs)
}

# ---------------------------------------------------------------------------
# optional packages
# ---------------------------------------------------------------------------

install_packages() {
  local distro_id distro_like pm
  read -r distro_id distro_like <<<"$(detect_distro)"
  pm="$(package_manager_for "$distro_id" "$distro_like")"

  [[ "$pm" != "unknown" ]] || die "no supported package manager found for '${distro_id}'"

  local -a packages=()
  case "$pm" in
    apk) packages=(git curl tmux vim less jq) ;;
    *)   packages=(git curl tmux vim less jq ripgrep fd-find htop) ;;
  esac

  local -a cmd=()
  case "$pm" in
    dnf)     cmd=(dnf install -y "${packages[@]}") ;;
    apt-get) cmd=(apt-get install -y "${packages[@]}") ;;
    pacman)  cmd=(pacman -S --needed --noconfirm "${packages[@]}") ;;
    zypper)  cmd=(zypper install -y "${packages[@]}") ;;
    apk)     cmd=(apk add "${packages[@]}") ;;
  esac

  if (( EUID != 0 )); then
    if command -v sudo >/dev/null 2>&1; then
      cmd=(sudo "${cmd[@]}")
    else
      die "--packages needs root or sudo; re-run as root or install manually: ${cmd[*]}"
    fi
  fi

  step "packages ($pm on $distro_id)"
  printf '  %s\n' "${cmd[*]}"
  if (( DRY_RUN )); then
    info "[dry-run] not executing the command above"
    return 0
  fi
  "${cmd[@]}"
}

# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------

parse_args() {
  while (( $# )); do
    case "$1" in
      -n|--dry-run)   DRY_RUN=1 ;;
      -u|--uninstall) UNINSTALL=1 ;;
      -p|--packages)  WITH_PACKAGES=1 ;;
      --prefix)
        (( $# >= 2 )) || usage_error "--prefix requires a directory"
        PREFIX="$2"
        shift
        ;;
      --prefix=*) PREFIX="${1#*=}" ;;
      -h|--help) usage; exit 0 ;;
      *) usage_error "unknown argument: $1" ;;
    esac
    shift
  done
}

main() {
  parse_args "$@"

  [[ -n "$PREFIX" ]] || die "--prefix cannot be empty"
  [[ "$PREFIX" == /* ]] || die "--prefix must be an absolute path (got '$PREFIX')"
  [[ "$PREFIX" != "/" ]] || die "refusing to install into /"

  PREFIX="${PREFIX%/}"
  [[ -d "$PREFIX" ]] || die "prefix directory does not exist: $PREFIX"

  local distro_id distro_like mode
  read -r distro_id distro_like <<<"$(detect_distro)"

  mode="apply"
  (( DRY_RUN )) && mode="dry-run"
  (( UNINSTALL )) && mode="$mode + uninstall"

  step "dotfiles installer"
  info "repository: $DOTFILES_DIR"
  info "prefix:     $PREFIX"
  info "distro:     $distro_id${distro_like:+ ($distro_like)}"
  info "mode:       $mode"

  if (( UNINSTALL )); then
    step "removing symlinks"
    uninstall_links
  else
    step "linking files"
    install_links
  fi

  if (( WITH_PACKAGES )); then
    install_packages
  fi

  step "summary"
  if (( UNINSTALL )); then
    info "removed:    $removed"
    info "left alone: $left_alone"
    info "absent:     $skipped"
    [[ -n "$BACKUP_DIR" ]] && info "backups are kept in: $BACKUP_DIR"
    if (( ! DRY_RUN )); then
      info "your previous files, if any, live under $PREFIX/.dotfiles-backup/"
      info "restore one with: mv <backup>/<file> $PREFIX/<file>"
    fi
  else
    info "linked:     $linked"
    info "backed up:  $backed_up"
    [[ -n "$BACKUP_DIR" ]] && info "backup dir: $BACKUP_DIR"
    info "$EXTRA_NOTE_SSH"
    if (( ! DRY_RUN )); then
      info "open a new shell (or run 'exec bash -l') to pick up the new config"
    fi
  fi

  if (( DRY_RUN )); then
    step "dry-run: nothing was changed"
  fi

  return 0
}

main "$@"
