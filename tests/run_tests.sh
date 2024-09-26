#!/usr/bin/env bash
#
# tests/run_tests.sh - self-test for this dotfiles repository.
#
# No external test framework and no shellcheck: everything here is plain bash.
# Run with: ./tests/run_tests.sh   (or: make test)
#
# The suite never touches your real home directory: every install runs against
# a throwaway prefix under mktemp -d.
#
set -uo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." >/dev/null 2>&1 && pwd -P)"

pass_count=0
fail_count=0

ok()   { pass_count=$((pass_count + 1)); printf '  ok    %s\n' "$1"; }
bad()  {
  fail_count=$((fail_count + 1))
  printf '  FAIL  %s\n' "$1"
  if [[ -n "${2:-}" ]]; then
    printf '        %s\n' "$2"
  fi
}
section() { printf '\n%s\n' "$1"; }

exists() {
  if [[ -e "$2" ]]; then ok "$1"; else bad "$1" "missing: $2"; fi
}

executable() {
  if [[ -x "$2" ]]; then ok "$1"; else bad "$1" "not executable: $2"; fi
}

contains() {
  local desc="$1" haystack="$2" needle="$3"
  if [[ "$haystack" == *"$needle"* ]]; then
    ok "$desc"
  else
    bad "$desc" "expected to find: $needle"
  fi
}

not_contains() {
  local desc="$1" haystack="$2" needle="$3"
  if [[ "$haystack" != *"$needle"* ]]; then
    ok "$desc"
  else
    bad "$desc" "did not expect: $needle"
  fi
}

link_to() {
  local desc="$1" link="$2" target="$3" actual expected
  expected="$(readlink -f -- "$target" 2>/dev/null || true)"
  actual="$(readlink -f -- "$link" 2>/dev/null || true)"
  if [[ -L "$link" && -n "$actual" && "$actual" == "$expected" ]]; then
    ok "$desc"
  else
    bad "$desc" "$link -> ${actual:-<not a symlink>} (want $expected)"
  fi
}

code_is() {
  local desc="$1" want="$2" got="$3" detail="${4:-}"
  if [[ "$want" == "$got" ]]; then
    ok "$desc"
  else
    bad "$desc" "exit status $got, want $want${detail:+ ($detail)}"
  fi
}

run() {
  output="$("$@" 2>&1)"
  status=$?
}

# Same as run(), but from inside a directory.
run_in() {
  local dir="$1"
  shift
  output="$(cd "$dir" && "$@" 2>&1)"
  status=$?
}

# Outside any git work tree, the tool must refuse to run.
refuses_outside_repo() {
  local desc="$1"
  local sandbox="$2"
  run_in "$sandbox" "$REPO_DIR/bin/git-branch-clean"
  code_is "$desc" 1 "$status"
  contains "$desc message" "$output" "not inside a git work tree"
}

shell_scripts() {
  printf '%s\n' \
    install.sh \
    bootstrap.sh \
    tests/run_tests.sh \
    bash/bashrc \
    bash/bash_aliases \
    bash/bash_functions.sh \
    zsh/zshrc \
    bin/backup-dir \
    bin/git-branch-clean \
    bin/note \
    bin/ports
}

# The link table this repository promises to create. Kept independent of
# install.sh on purpose: if the two drift apart, the tests fail.
expected_pairs() {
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
bin/backup-dir .local/bin/backup-dir
bin/git-branch-clean .local/bin/git-branch-clean
bin/note .local/bin/note
bin/ports .local/bin/ports
PAIRS
}

# ---------------------------------------------------------------------------
# 1. syntax
# ---------------------------------------------------------------------------
test_syntax() {
  local script
  section "syntax: bash -n on every shell script"
  while IFS= read -r script; do
    if bash -n "$REPO_DIR/$script" 2>/dev/null; then
      ok "bash -n $script"
    else
      bad "bash -n $script" "$(bash -n "$REPO_DIR/$script" 2>&1 | head -n 1)"
    fi
  done < <(shell_scripts)

  if command -v zsh >/dev/null 2>&1; then
    if zsh -n "$REPO_DIR/zsh/zshrc" 2>/dev/null; then
      ok "zsh -n zsh/zshrc"
    else
      bad "zsh -n zsh/zshrc"
    fi
  fi
}

# ---------------------------------------------------------------------------
# 2. repository layout
# ---------------------------------------------------------------------------
test_layout() {
  section "layout: required files and permissions"
  exists "README.md" "$REPO_DIR/README.md"
  exists "CHANGELOG.md" "$REPO_DIR/CHANGELOG.md"
  exists "LICENSE" "$REPO_DIR/LICENSE"
  exists ".gitignore" "$REPO_DIR/.gitignore"
  exists "Makefile" "$REPO_DIR/Makefile"
  exists "ssh/config.example" "$REPO_DIR/ssh/config.example"
  exists "git/gitconfig" "$REPO_DIR/git/gitconfig"
  exists "git/gitignore_global" "$REPO_DIR/git/gitignore_global"
  exists "vim/vimrc" "$REPO_DIR/vim/vimrc"
  exists "tmux/tmux.conf" "$REPO_DIR/tmux/tmux.conf"
  exists "zsh/zsh_plugins.txt" "$REPO_DIR/zsh/zsh_plugins.txt"

  executable "install.sh is executable" "$REPO_DIR/install.sh"
  executable "bootstrap.sh is executable" "$REPO_DIR/bootstrap.sh"
  executable "tests/run_tests.sh is executable" "$REPO_DIR/tests/run_tests.sh"
  executable "bin/git-branch-clean is executable" "$REPO_DIR/bin/git-branch-clean"
  executable "bin/ports is executable" "$REPO_DIR/bin/ports"
  executable "bin/note is executable" "$REPO_DIR/bin/note"
  executable "bin/backup-dir is executable" "$REPO_DIR/bin/backup-dir"
}

# ---------------------------------------------------------------------------
# 3. --help output
# ---------------------------------------------------------------------------
test_help() {
  local script name
  section "help: every entry point has usage output"

  run "$REPO_DIR/install.sh" --help
  code_is "install.sh --help exits 0" 0 "$status"
  contains "install.sh --help mentions Usage" "$output" "Usage: install.sh"
  contains "install.sh --help documents --dry-run" "$output" "--dry-run"
  contains "install.sh --help documents --uninstall" "$output" "--uninstall"

  run "$REPO_DIR/bootstrap.sh" --help
  code_is "bootstrap.sh --help exits 0" 0 "$status"
  contains "bootstrap.sh --help mentions Usage" "$output" "Usage: bootstrap.sh"

  for script in "$REPO_DIR"/bin/*; do
    name="${script##*/}"
    run "$script" --help
    code_is "bin/$name --help exits 0" 0 "$status"
    contains "bin/$name --help prints usage" "$output" "Usage:"
  done
}

# ---------------------------------------------------------------------------
# 4. dry run
# ---------------------------------------------------------------------------
test_dry_run() {
  local prefix="$SANDBOX/dryrun" pair src dest before after
  section "dry-run: reports the plan and changes nothing"
  mkdir -p "$prefix"
  printf 'legacy bashrc\n' >"$prefix/.bashrc"

  before="$(find "$prefix" -mindepth 1 | sort)"
  run "$REPO_DIR/install.sh" --dry-run --prefix "$prefix"
  code_is "install.sh --dry-run exits 0" 0 "$status"
  contains "dry-run announces itself" "$output" "[dry-run]"

  while read -r src dest; do
    contains "dry-run plans $dest" "$output" "$prefix/$dest -> $REPO_DIR/$src"
  done < <(expected_pairs)

  after="$(find "$prefix" -mindepth 1 | sort)"
  if [[ "$before" == "$after" ]]; then
    ok "dry-run created no files"
  else
    bad "dry-run created no files" "$(diff <(printf '%s\n' "$before") <(printf '%s\n' "$after") | head -n 3)"
  fi
  contains "dry-run left the legacy file untouched" "$(cat "$prefix/.bashrc")" "legacy bashrc"
  if [[ ! -d "$prefix/.dotfiles-backup" ]]; then
    ok "dry-run created no backup directory"
  else
    bad "dry-run created no backup directory"
  fi
}

# ---------------------------------------------------------------------------
# 5. install
# ---------------------------------------------------------------------------
test_install() {
  local prefix="$SANDBOX/install" pair src dest backups
  section "install: symlinks, backups, idempotency"
  mkdir -p "$prefix"
  printf 'legacy bashrc\n' >"$prefix/.bashrc"
  printf '[user]\n\tname = legacy\n' >"$prefix/.gitconfig"

  run "$REPO_DIR/install.sh" --prefix "$prefix"
  code_is "install exits 0" 0 "$status"
  contains "install reports the link count" "$output" "linked:"

  while read -r src dest; do
    link_to "$dest links to $src" "$prefix/$dest" "$REPO_DIR/$src"
  done < <(expected_pairs)

  backups="$(find "$prefix/.dotfiles-backup" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')"
  code_is "exactly one backup directory" 1 "$backups"

  local backup_dir
  backup_dir="$(find "$prefix/.dotfiles-backup" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
  if [[ -f "$backup_dir/.bashrc" ]]; then
    contains "legacy .bashrc was preserved" "$(cat "$backup_dir/.bashrc")" "legacy bashrc"
  else
    bad "legacy .bashrc was preserved" "no .bashrc under $backup_dir"
  fi
  exists "legacy .gitconfig was preserved" "$backup_dir/.gitconfig"

  # second run: idempotent
  run "$REPO_DIR/install.sh" --prefix "$prefix"
  code_is "second install exits 0" 0 "$status"
  contains "second install reports already-linked files" "$output" "already linked"
  contains "second install backs nothing up" "$output" "backed up:  0"
  backups="$(find "$prefix/.dotfiles-backup" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')"
  code_is "second install adds no backup directory" 1 "$backups"
  link_to ".bashrc still points at the repo" "$prefix/.bashrc" "$REPO_DIR/bash/bashrc"
}

# ---------------------------------------------------------------------------
# 6. uninstall
# ---------------------------------------------------------------------------
test_uninstall() {
  local prefix="$SANDBOX/install" pair src dest backups
  section "uninstall: removes only our symlinks"
  run "$REPO_DIR/install.sh" --uninstall --prefix "$prefix"
  code_is "uninstall exits 0" 0 "$status"

  while read -r src dest; do
    if [[ -L "$prefix/$dest" ]]; then
      bad "$dest was removed" "still a symlink"
    else
      ok "$dest was removed"
    fi
  done < <(expected_pairs)

  backups="$(find "$prefix/.dotfiles-backup" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')"
  code_is "uninstall keeps the backup directory" 1 "$backups"

  run "$REPO_DIR/install.sh" --uninstall --prefix "$prefix"
  code_is "second uninstall exits 0" 0 "$status"

  # a plain file that is not ours must survive
  printf 'not ours\n' >"$prefix/.vimrc"
  run "$REPO_DIR/install.sh" --uninstall --prefix "$prefix"
  code_is "uninstall tolerates foreign files" 0 "$status"
  contains "foreign .vimrc left alone" "$(cat "$prefix/.vimrc" 2>/dev/null)" "not ours"
  rm -f "$prefix/.vimrc"
}

# ---------------------------------------------------------------------------
# 7. argument validation
# ---------------------------------------------------------------------------
test_arguments() {
  section "arguments: install.sh rejects bad input"
  run "$REPO_DIR/install.sh" --definitely-not-a-flag
  code_is "unknown flag exits 2" 2 "$status"
  contains "unknown flag prints usage" "$output" "Usage:"

  run "$REPO_DIR/install.sh" --prefix
  code_is "missing --prefix value exits 2" 2 "$status"

  run "$REPO_DIR/install.sh" --prefix relative/path
  code_is "relative prefix is rejected" 1 "$status"
  contains "relative prefix explains itself" "$output" "absolute path"

  run "$REPO_DIR/install.sh" --prefix /nonexistent-dotfiles-prefix
  code_is "missing prefix directory is rejected" 1 "$status"
}

# ---------------------------------------------------------------------------
# 8. shell configuration actually loads
# ---------------------------------------------------------------------------
test_shell_config() {
  local tmp="$SANDBOX/shellchestra"
  section "shell config: functions and aliases load and behave"
  mkdir -p "$tmp"

  run bash -c "set -euo pipefail; source '$REPO_DIR/bash/bash_functions.sh'; for f in mkcd gclean serve gsync bak; do declare -F \"\$f\" >/dev/null || exit 1; done"
  code_is "bash_functions.sh defines the five helpers" 0 "$status"

  run bash -c "source '$REPO_DIR/bash/bash_aliases'; alias gs >/dev/null"
  code_is "bash_aliases loads" 0 "$status"

  run bash -c "source '$REPO_DIR/bash/bashrc'; printf 'alive\n'"
  code_is "bashrc returns cleanly when non-interactive" 0 "$status"
  contains "bashrc keeps the shell usable" "$output" "alive"

  run bash -c "source '$REPO_DIR/bash/bash_functions.sh'; mkcd '$tmp/created/deep' >/dev/null; printf '%s' \"\$PWD\""
  code_is "mkcd succeeds" 0 "$status"
  code_is "mkcd changes directory" "$tmp/created/deep" "$output"
  exists "mkcd created the directory" "$tmp/created/deep"

  run bash -c "source '$REPO_DIR/bash/bash_functions.sh'; mkcd"
  code_is "mkcd without arguments exits 2" 2 "$status"

  printf 'payload\n' >"$tmp/file.txt"
  run bash -c "source '$REPO_DIR/bash/bash_functions.sh'; bak '$tmp/file.txt'"
  code_is "bak succeeds" 0 "$status"
  local backups
  backups="$(find "$tmp" -maxdepth 1 -name 'file.txt.bak-*' | wc -l | tr -d ' ')"
  code_is "bak created one timestamped copy" 1 "$backups"

  run bash -c "source '$REPO_DIR/bash/bash_functions.sh'; bak '$tmp/does-not-exist'"
  code_is "bak rejects a missing file" 1 "$status"

  run bash -c "source '$REPO_DIR/bash/bash_functions.sh'; serve 70000"
  code_is "serve rejects an out-of-range port" 2 "$status"

  run bash -c "source '$REPO_DIR/bash/bash_functions.sh'; serve abc"
  code_is "serve rejects a non-numeric port" 2 "$status"
}

# ---------------------------------------------------------------------------
# 9. bin/ scripts behave
# ---------------------------------------------------------------------------
test_bin_scripts() {
  local tmp="$SANDBOX/bin" notes archive
  section "bin/: helpers do real work"
  mkdir -p "$tmp"

  notes="$tmp/notes.md"
  run "$REPO_DIR/bin/note" --file "$notes" --tag work "rolled back the api"
  code_is "note exits 0" 0 "$status"
  exists "note created the file" "$notes"
  contains "note writes a markdown header" "$(cat "$notes")" "# Notes"
  contains "note writes the tag" "$(cat "$notes")" '`work` rolled back the api'
  contains "note writes a timestamp" "$(cat "$notes")" "- [$(date +%Y-%m-%d)"

  run "$REPO_DIR/bin/note"
  code_is "note without text exits 2" 2 "$status"

  mkdir -p "$tmp/source/sub"
  printf 'hello\n' >"$tmp/source/a.txt"
  printf 'world\n' >"$tmp/source/sub/b.txt"
  run "$REPO_DIR/bin/backup-dir" --output "$tmp/archives" --label demo "$tmp/source"
  code_is "backup-dir exits 0" 0 "$status"
  archive="$(find "$tmp/archives" -name 'demo-*.tar.gz' | head -n 1)"
  exists "backup-dir wrote an archive" "$archive"
  if tar -tzf "$archive" 2>/dev/null | grep -q 'source/a.txt'; then
    ok "archive contains the source tree"
  else
    bad "archive contains the source tree"
  fi

  run "$REPO_DIR/bin/backup-dir" "$tmp/does-not-exist"
  code_is "backup-dir rejects a missing path" 1 "$status"

  run "$REPO_DIR/bin/backup-dir" --level 0 "$tmp/source"
  code_is "backup-dir rejects a bad compression level" 2 "$status"

  run "$REPO_DIR/bin/note" --nope
  code_is "note rejects unknown options" 2 "$status"

  if command -v ss >/dev/null 2>&1 || command -v netstat >/dev/null 2>&1; then
    run "$REPO_DIR/bin/ports" --tcp
    code_is "ports runs against the real socket table" 0 "$status"
  fi
}

# ---------------------------------------------------------------------------
# 10. git-branch-clean against a throwaway repository
# ---------------------------------------------------------------------------
test_git_branch_clean() {
  local repo="$SANDBOX/gitrepo"
  section "git-branch-clean: deletes only merged branches"
  if ! command -v git >/dev/null 2>&1; then
    printf '  skip  git is not installed\n'
    return 0
  fi

  mkdir -p "$repo"
  git -C "$repo" init -q -b main
  git -C "$repo" config user.email "test@example.com"
  git -C "$repo" config user.name "Test"
  printf 'one\n' >"$repo/file.txt"
  git -C "$repo" add file.txt
  git -C "$repo" commit -qm "first"
  git -C "$repo" branch feature-merged
  git -C "$repo" checkout -q -b feature-open
  printf 'two\n' >>"$repo/file.txt"
  git -C "$repo" commit -qam "second"
  git -C "$repo" checkout -q main

  run_in "$repo" "$REPO_DIR/bin/git-branch-clean" --base main --dry-run
  code_is "git-branch-clean --dry-run exits 0" 0 "$status"
  contains "dry-run lists the merged branch" "$output" "feature-merged"
  not_contains "dry-run keeps unmerged branches out" "$output" "feature-open"
  refuses_outside_repo "git-branch-clean refuses to run outside a work tree" "$SANDBOX"
  if git -C "$repo" show-ref --verify --quiet refs/heads/feature-merged; then
    ok "dry-run deleted nothing"
  else
    bad "dry-run deleted nothing"
  fi

  run_in "$repo" "$REPO_DIR/bin/git-branch-clean" --base main
  code_is "git-branch-clean exits 0" 0 "$status"
  if git -C "$repo" show-ref --verify --quiet refs/heads/feature-merged; then
    bad "merged branch was deleted"
  else
    ok "merged branch was deleted"
  fi
  if git -C "$repo" show-ref --verify --quiet refs/heads/feature-open; then
    ok "unmerged branch was kept"
  else
    bad "unmerged branch was kept"
  fi
}

# ---------------------------------------------------------------------------
# 11. config files parse
# ---------------------------------------------------------------------------
test_configs() {
  local gitconfig="$REPO_DIR/git/gitconfig"
  section "config files: git, gitignore, Makefile"

  if command -v git >/dev/null 2>&1; then
    run git config --file "$gitconfig" --list
    code_is "gitconfig parses" 0 "$status"
    contains "gitconfig sets alias.st" "$output" "alias.st=status"
    contains "gitconfig sets alias.lg" "$output" "alias.lg=log --graph"
    contains "gitconfig sets pull.rebase false" "$output" "pull.rebase=false"
    contains "gitconfig sets init.defaultBranch main" "$output" "init.defaultbranch=main"
    contains "gitconfig sets diff.algorithm histogram" "$output" "diff.algorithm=histogram"
  else
    printf '  skip  git is not installed\n'
  fi

  contains "gitignore_global ignores __pycache__" "$(cat "$REPO_DIR/git/gitignore_global")" "__pycache__/"
  contains "gitignore_global ignores .env" "$(cat "$REPO_DIR/git/gitignore_global")" ".env"

  local makefile
  makefile="$(cat "$REPO_DIR/Makefile")"
  contains "Makefile has an install target" "$makefile" "install:"
  contains "Makefile has a dry-run target" "$makefile" "dry-run:"
  contains "Makefile has an uninstall target" "$makefile" "uninstall:"
  contains "Makefile has a lint target" "$makefile" "lint:"
  contains "Makefile has a test target" "$makefile" "test:"
}

# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------
main() {
  SANDBOX="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-tests.XXXXXX")"
  # shellcheck disable=SC2064
  trap 'rm -rf "$SANDBOX"' EXIT INT TERM

  printf 'dotfiles self-test\nrepository: %s\n' "$REPO_DIR"

  test_syntax
  test_layout
  test_help
  test_dry_run
  test_install
  test_uninstall
  test_arguments
  test_shell_config
  test_bin_scripts
  test_git_branch_clean
  test_configs

  printf '\ntests: %d passed, %d failed\n' "$pass_count" "$fail_count"
  (( fail_count == 0 )) || exit 1
  exit 0
}

main "$@"
