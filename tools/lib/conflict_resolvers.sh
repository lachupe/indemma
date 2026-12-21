# Sourced by tools/land.sh and tools/land_package.sh: the conflicts a merge into a landing tree resolves by script, one place
# for both (FIX.1212). In a repository mid-merge: tests/architecture_allowlist.json and tests/architecture_smoke.gd by
# tools/merge_allowlist.py, the fact registry and its page by tools/facts.py merge; regenerate_shared_lists makes tests/tiers.txt and the facts table
# equal to their generators after any merge (tiers.py --write, facts.py table --write) and commits a difference. One line per resolution on stdout; what a
# tool says goes to stderr. Anything else stays unmerged for the caller.
resolve_script_conflicts() {
  if git diff --name-only --diff-filter=U | grep -q -x -E 'tests/architecture_(allowlist\.json|smoke\.gd)'; then
    python3 tools/merge_allowlist.py >&2 \
      && git add -- tests/architecture_allowlist.json tests/architecture_smoke.gd && echo "architecture allowlist merged by tools/merge_allowlist.py"
  fi
  if git diff --name-only --diff-filter=U | grep -q -x -E 'docs/contracts/facts\.json|docs/architecture/where-things-are-decided\.md'; then
    python3 tools/facts.py merge >&2 \
      && git add -- docs/contracts/facts.json docs/architecture/where-things-are-decided.md \
      && echo "fact registry merged by row, its page regenerated (tools/facts.py merge)"
  fi
  return 0
}

regenerate_shared_lists_here() {
  local log="$1" i cmd
  local -a ran=()
  local generators=("tools/tiers.py --write" "tools/facts.py table --write")
  local outputs=("tests/tiers.txt" "docs/architecture/where-things-are-decided.md")
  : > "$log"
  for i in "${!generators[@]}"; do
    read -ra cmd <<< "${generators[i]}"
    [[ -f "${cmd[0]}" && -f "${outputs[i]}" ]] || continue
    echo "== ${generators[i]}" >> "$log"
    ran+=("${outputs[i]}")
    python3 "${cmd[@]}" >> "$log" 2>&1 \
      || { echo "${generators[i]} failed on the merged tree ($(tail -n 1 "$log"))"; return 1; }
  done
  (( ${#ran[@]} )) || return 0
  git diff --quiet -- "${ran[@]}" 2>/dev/null && return 0
  git add -- "${ran[@]}" && git -c user.email=lachupe@gmail.com commit -q -m "Regenerate the shared lists after the merge" -- "${ran[@]}" \
    || { echo "committing the regenerated shared lists failed"; return 2; }
  echo "regenerated the shared lists after the merge ($(git diff --name-only HEAD~1 HEAD | paste -sd' '))"
}

regenerate_shared_lists() {
  local log="$1" aside f said rc
  local -a untracked=()
  mapfile -t untracked < <(git ls-files --others --exclude-standard -- 'tests/*_smoke.gd')
  aside="$(mktemp -d)"
  for f in "${untracked[@]+"${untracked[@]}"}"; do mv -- "$f" "$aside/${f//\//__}"; done
  said="$(regenerate_shared_lists_here "$log")" && rc=0 || rc=$?
  for f in "${untracked[@]+"${untracked[@]}"}"; do mv -- "$aside/${f//\//__}" "$f"; done
  rmdir "$aside" 2>/dev/null
  [[ -z "$said" ]] || echo "$said"
  return "$rc"
}
