resolve_script_conflicts() {
  local -a architecture_conflicts=()
  mapfile -t architecture_conflicts < <(git diff --name-only --diff-filter=U -- tests/architecture_allowlist.json tests/architecture_smoke.gd)
  if (( ${#architecture_conflicts[@]} )); then
    python3 tools/merge_allowlist.py >&2 \
      && git add -- "${architecture_conflicts[@]}" && echo "architecture allowlist merged by tools/merge_allowlist.py"
  fi
  if grep -q -x -E 'docs/contracts/facts\.json|docs/architecture/where-things-are-decided\.md' <(git diff --name-only --diff-filter=U); then
    python3 tools/facts.py merge >&2 \
      && git add -- docs/contracts/facts.json docs/architecture/where-things-are-decided.md \
      && echo "fact registry merged by row, its page regenerated (tools/facts.py merge)"
  fi
  return 0
}

regenerate_shared_lists() {
  local log="$1" i cmd
  local -a ran=()
  local generators=("tools/tiers.py --write --tracked" "tools/facts.py table --write")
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
