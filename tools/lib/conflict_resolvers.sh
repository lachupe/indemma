# Sourced by tools/land.sh and tools/land_package.sh: the conflicts a merge into a landing tree resolves by script, one place
# for both (FIX.1212). In a repository mid-merge: tests/architecture_allowlist.json and tests/architecture_smoke.gd by
# tools/merge_allowlist.py, the fact registry and its page by tools/facts.py merge. One line per resolution on stdout; what a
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
