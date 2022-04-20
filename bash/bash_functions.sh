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
gclean() {
  local force=0
  case "${1:-}" in
    --force|-f) force=1 ;;
    --help|-h)
      printf 'usage: gclean [--force]\n'
      printf '  removes local branches merged into main/master (or the upstream HEAD).\n'
      printf '  --force uses git branch -D, i.e. it also drops unmerged branches.\n'
      return 0
      ;;
    '') ;;
    *) printf 'gclean: unknown argument: %s\n' "$1" >&2; return 2 ;;
  esac

  command -v git >/dev/null 2>&1 || { printf 'gclean: git not found\n' >&2; return 1; }
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
    printf 'gclean: not inside a git work tree\n' >&2
    return 1
  }

  local base current
  base="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)"
  base="${base#origin/}"
  if [[ -z "$base" ]]; then
    for candidate in main master; do
      if git show-ref --verify --quiet "refs/heads/$candidate"; then
        base="$candidate"
        break
      fi
    done
  fi
  [[ -n "$base" ]] || { printf 'gclean: cannot determine a base branch\n' >&2; return 1; }

  current="$(git symbolic-ref --quiet --short HEAD 2>/dev/null || true)"
  if [[ "$current" == "$base" ]]; then
    printf 'gclean: you are on %s, switch to the branch you want to keep first\n' "$base" >&2
    return 1
  fi

  local -a victims=()
  while IFS= read -r branch; do
    [[ -n "$branch" ]] || continue
    [[ "$branch" == "$base" || "$branch" == "$current" ]] && continue
    victims+=("$branch")
  done < <(git branch --merged "$base" --format='%(refname:short)')

  if (( ${#victims[@]} == 0 )); then
    printf 'gclean: nothing to delete (base: %s)\n' "$base"
    return 0
  fi

  local branch
  for branch in "${victims[@]}"; do
    if (( force )); then
      git branch -D "$branch"
    else
      git branch -d "$branch"
    fi
  done
  printf 'gclean: processed %d branch(es) against %s\n' "${#victims[@]}" "$base"
}

# serve [port] [dir] : throwaway HTTP server (defaults 8000 and $PWD).
serve() {
  local port="${1:-8000}" dir="${2:-$PWD}"

  case "$port" in
    --help|-h)
      printf 'usage: serve [port] [directory]\n'
      printf '  port defaults to 8000, directory to the current one.\n'
      return 0
      ;;
  esac

  [[ "$port" =~ ^[0-9]+$ ]] || { printf 'serve: port must be numeric (got %s)\n' "$port" >&2; return 2; }
  (( port >= 1 && port <= 65535 )) || { printf 'serve: port out of range: %s\n' "$port" >&2; return 2; }
  [[ -d "$dir" ]] || { printf 'serve: not a directory: %s\n' "$dir" >&2; return 2; }
  command -v python3 >/dev/null 2>&1 || { printf 'serve: python3 not found\n' >&2; return 1; }

  printf 'serving %s on http://localhost:%s (Ctrl-C to stop)\n' "$dir" "$port"
  ( cd -- "$dir" && python3 -m http.server "$port" )
}

# gsync : fast-forward the current branch from its upstream, pruning stale refs.
gsync() {
  case "${1:-}" in
    --help|-h)
      printf 'usage: gsync\n  fetch --prune, then rebase the current branch on its upstream.\n'
      return 0
      ;;
    '') ;;
    *) printf 'gsync: unexpected argument: %s\n' "$1" >&2; return 2 ;;
  esac

  command -v git >/dev/null 2>&1 || { printf 'gsync: git not found\n' >&2; return 1; }
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
    printf 'gsync: not inside a git work tree\n' >&2
    return 1
  }
  if [[ -n "$(git status --porcelain)" ]]; then
    printf 'gsync: working tree is dirty, commit or stash first\n' >&2
    return 1
  fi

  local upstream
  upstream="$(git rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || true)"
  if [[ -z "$upstream" ]]; then
    printf 'gsync: no upstream set for the current branch\n' >&2
    return 1
  fi

  git fetch --all --prune --tags --quiet
  git rebase --autostash "$upstream"
}

# bak <file> : copy a file next to itself with a timestamp suffix.
bak() {
  case "${1:-}" in
    --help|-h)
      printf 'usage: bak <file>\n  creates <file>.bak-YYYYmmdd-HHMMSS\n'
      return 0
      ;;
  esac
  if (( $# != 1 )) || [[ -z "$1" ]]; then
    printf 'usage: bak <file>\n' >&2
    return 2
  fi
  [[ -e "$1" ]] || { printf 'bak: no such file: %s\n' "$1" >&2; return 1; }
  [[ -f "$1" ]] || { printf 'bak: not a regular file: %s\n' "$1" >&2; return 2; }

  local target="$1.bak-$(date +%Y%m%d-%H%M%S)"
  cp -p -- "$1" "$target"
  printf '%s -> %s\n' "$1" "$target"
}
