#!/usr/bin/env bash
# File claims between parallel sessions (docs/current/testing-and-tools.md, "Landing and claims"): a claim says which files a branch is
# editing, so another session asks before touching them. Claims live in the repository's common git directory
# (`.git/claims/<branch>`), shared by every worktree and never committed. They inform, they do not lock: agreeing
# uses the status board, and tools/land.sh warns when a landing touches a file another live branch claimed.
#
#   tools/claim.sh --session="RC: name" <path>...   claim paths (files or directories) for the current branch
#   tools/claim.sh --release [<path>...]            release those paths, or every claim of the current branch
#   tools/claim.sh --list                           every claim: branch, session, since, paths
#   tools/claim.sh --check <path>...                exit 1 and say whose when another branch claims one of them
set -uo pipefail
cd "$(dirname "$0")/.."
dir="$(cd "$(git rev-parse --git-common-dir)" && pwd)/claims"
mkdir -p "$dir"
branch="$(git symbolic-ref --short -q HEAD || echo detached)"
file="$dir/${branch//\//__}"

session="" mode=claim paths=()
for argument in "$@"; do
  case "$argument" in
    --session=*) session="${argument#--session=}" ;;
    --release) mode=release ;;
    --list) mode=list ;;
    --check) mode=check ;;
    *) paths+=("${argument%/}") ;;
  esac
done

# A claimed path covers itself and, for a directory, everything under it.
covers() { [[ "$2" == "$1" || "$2" == "$1"/* ]]; }

case "$mode" in
  claim)
    [[ -n "$session" && ${#paths[@]} -gt 0 ]] || { echo "claim.sh: --session=... and at least one path" >&2; exit 2; }
    # Files every session appends to are never claimed whole (a claim on them made every other landing warn, 2026-10-01).
    # CHANGELOG.md is written by land.sh (AGT.2), TODO.md is generated.
    for path in "${paths[@]}"; do
      case "$path" in CHANGELOG.md|TODO.md|docs/tasks/pipeline.md)
        echo "claim.sh: $path is shared by every session and is not claimed; propose it in the hand-over or a Changelog: trailer" >&2; exit 2 ;; esac
    done
    [[ -f "$file" ]] || printf '# branch: %s\n# session: %s\n# since: %s\n' "$branch" "$session" "$(date '+%Y-%m-%d %H:%M')" > "$file"
    for path in "${paths[@]}"; do grep -qxF "$path" "$file" || echo "$path" >> "$file"; done
    "$0" --check "${paths[@]}" || true
    echo "claim.sh: $branch claims $(grep -vc '^#' "$file") path(s)" ;;
  release)
    [[ -f "$file" ]] || exit 0
    if (( ${#paths[@]} == 0 )); then rm -f "$file"; echo "claim.sh: released every claim of $branch"; exit 0; fi
    for path in "${paths[@]}"; do grep -vxF "$path" "$file" > "$file.new"; mv "$file.new" "$file"; done
    grep -qv '^#' "$file" || rm -f "$file" ;;
  list)
    for claim in "$dir"/*; do
      [[ -f "$claim" ]] || continue
      echo "== $(sed -n 's/^# branch: //p' "$claim") ($(sed -n 's/^# session: //p' "$claim"), since $(sed -n 's/^# since: //p' "$claim"))"
      grep -v '^#' "$claim" | sed 's/^/   /'
    done ;;
  check)
    clash=0
    for claim in "$dir"/*; do
      [[ -f "$claim" && "$claim" != "$file" ]] || continue
      while IFS= read -r held; do
        [[ -z "$held" || "$held" == \#* ]] && continue
        for path in "${paths[@]}"; do
          if covers "$held" "$path" || covers "$path" "$held"; then
            echo "claim.sh: $path is claimed by $(sed -n 's/^# session: //p' "$claim") ($(sed -n 's/^# branch: //p' "$claim")): $held"
            clash=1
          fi
        done
      done < "$claim"
    done
    exit "$clash" ;;
esac
