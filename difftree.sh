#!/usr/bin/env bash
# difftree [BASE]: changed files on top, the delta diff of the selected file below.
# Two views, t switches between them:
#   branch       every file changed since the merge-base with BASE (default origin/develop,
#                else the remote's default branch), uncommitted and untracked included
#   uncommitted  only staged, unstaged and untracked files
# The list and the open diff refresh by themselves when files change, get committed or the
# branch is rebased. A refresh sends the diff back to its top, so while it is scrolled the
# header announces the change instead; r or moving to another file catches up.
# Keys: t view, j/k files, g/G first/last, ^d/^u or J/K scroll the diff, enter nvim at the
# first change, o Cursor at the first change, / search names (esc back), r reload, q quit.
set -euo pipefail
export GIT_OPTIONAL_LOCKS=0

# Prints the revision the current view diffs against.
diff_base() {
  if [[ "$(<"$DIFFTREE_VIEW")" == branch ]]; then git merge-base "$DIFFTREE_BASE" HEAD; else echo HEAD; fi
}

view_header() {
  local branch
  branch="$(git branch --show-current)"
  branch="${branch:-detached HEAD}"
  if [[ "$(<"$DIFFTREE_VIEW")" == branch ]]; then
    echo "$branch: all changes vs $DIFFTREE_BASE  [t: uncommitted only]"
  else
    echo "$branch: uncommitted only  [t: all changes vs $DIFFTREE_BASE]"
  fi
}

# Prints the state of the view: header, base, files and their modification times.
snapshot() {
  local files
  files="$("$0" __list)"
  view_header
  diff_base
  echo "$files"
  echo "$files" | cut -c4- | tr '\n' '\0' | xargs -0 /usr/bin/stat -f '%Fm %z %N' 2>/dev/null || true
}

# Records the current state as shown and prints the fzf actions that show it.
refresh_actions() {
  snapshot >"$DIFFTREE_VIEW.shown"
  /bin/rm -f "$DIFFTREE_VIEW.scrolled"
  echo "change-header($(view_header))+reload-sync($0 __list)"
}

if [[ "${1:-}" == "__refresh" ]]; then
  refresh_actions
  exit
fi

if [[ "${1:-}" == "__toggle" ]]; then
  if [[ "$(<"$DIFFTREE_VIEW")" == branch ]]; then
    echo uncommitted >"$DIFFTREE_VIEW"
  else
    echo branch >"$DIFFTREE_VIEW"
  fi
  echo "first+$(refresh_actions)"
  exit
fi

if [[ "${1:-}" == "__list" ]]; then
  {
    git diff --name-status "$(diff_base)"
    git ls-files --others --exclude-standard | sed 's/^/?\t/'
  } | awk -F'\t' '{ printf "%s  %s\n", substr($1, 1, 1), $NF }' | sort -k2
  exit
fi

if [[ "${1:-}" == "__watch" ]]; then
  while sleep 2; do
    current="$(snapshot)" || continue
    [[ "$current" == "$(<"$DIFFTREE_VIEW.shown")" ]] && continue
    if [[ -e "$DIFFTREE_VIEW.scrolled" ]]; then
      actions="change-header($(view_header)  [changed, r: refresh])"
    else
      actions="$(refresh_actions)" || continue
    fi
    curl -s --unix-socket "$DIFFTREE_VIEW.sock" http://localhost -d "$actions" || true
  done
  exit
fi

if [[ "${1:-}" == "__preview" ]]; then
  status="$2" file="$3"
  if [[ "$status" == "?" ]]; then
    git diff --no-index -- /dev/null "$file" || true
  else
    git diff "$(diff_base)" -- "$file"
  fi | delta --paging=never --width="${FZF_PREVIEW_COLUMNS:-80}"
  exit
fi

if [[ "${1:-}" == "__line" ]]; then
  git diff -U0 "$(diff_base)" -- "$2" 2>/dev/null \
    | sed -nE 's/^@@ -[0-9,]+ \+([0-9]+).*/\1/p' | head -1 | rg . || echo 1
  exit
fi

self="$(realpath "$0")"
cd "$(git rev-parse --show-toplevel)"

base="${1:-}"
if [[ -z "$base" ]]; then
  for candidate in origin/develop origin/HEAD origin/main origin/master main master HEAD; do
    if git rev-parse --verify --quiet "$candidate^{commit}" >/dev/null; then
      base="$candidate"
      break
    fi
  done
fi

git merge-base "$base" HEAD >/dev/null
DIFFTREE_BASE="$base"
DIFFTREE_VIEW="$(mktemp -t difftree)"
export DIFFTREE_BASE DIFFTREE_VIEW
echo branch >"$DIFFTREE_VIEW"
snapshot >"$DIFFTREE_VIEW.shown"
files="$("$self" __list)"
"$self" __watch &
watcher=$!
trap 'kill "$watcher" 2>/dev/null || true; /bin/rm -f "$DIFFTREE_VIEW" "$DIFFTREE_VIEW".{sock,shown,scrolled}' EXIT
scrolled="execute-silent(touch $DIFFTREE_VIEW.scrolled)"
vim_keys="j,k,g,G,J,K,r,q,o,t,/"

printf '%s' "${files:+$files$'\n'}" | fzf \
  --listen="$DIFFTREE_VIEW.sock" \
  --ansi --no-input --layout=reverse --no-sort --cycle \
  --border=none --info=inline-right \
  --header="$(view_header)" \
  --preview="$self __preview {1} {2}" \
  --preview-window='down,70%,border-top,wrap' \
  --bind="j:down,k:up,g:first,G:last" \
  --bind="J:preview-down+$scrolled,K:preview-up+$scrolled" \
  --bind="ctrl-d:preview-half-page-down+$scrolled,ctrl-u:preview-half-page-up+$scrolled" \
  --bind="preview-scroll-down:preview-down+$scrolled,preview-scroll-up:preview-up+$scrolled" \
  --bind="focus:execute-silent(/bin/rm -f $DIFFTREE_VIEW.scrolled)" \
  --bind="r:transform($self __refresh)" \
  --bind="t:transform($self __toggle)" \
  --bind="q:abort" \
  --bind="enter:execute(\${EDITOR:-nvim} +\$($self __line {2}) {2})" \
  --bind="o:execute-silent(cursor -g {2}:\$($self __line {2}))" \
  --bind="/:show-input+unbind($vim_keys)" \
  --bind="esc:transform:[[ \$FZF_INPUT_STATE == enabled ]] && echo 'hide-input+clear-query+rebind($vim_keys)' || echo abort"
