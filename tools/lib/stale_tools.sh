# Sourced by tools/land_package.sh and tools/land.sh: is the checkout a landing runs from missing landing tools that main has?
# (2026-11-29: packages s1129a.. ran tools/land_package.sh from a checkout 373 commits behind main, without the ADR index merge
# hook, and dropped the Bree branch; FIX.705.) The user's condition: "Hopefully this refuse to run from a stale checkout will not
# become a constant setback for long running bakes", so the check is made ONCE, at the start, before any merge, lock or bake;
# never mid-run, never after the bake, and a --resume skips it (its kept worktree is the package's own).
#
#   stale_tools CHECKOUT REF PATH...   prints the files under PATH... that REF changed since CHECKOUT's HEAD left it (the merge base),
#                                     one a line; nothing when the checkout has them all. Only those paths count (the landing tools),
#                                     never data, docs or tests; the checkout's own newer tool changes (a branch) do not count.
#   stale_tools_refusal CHECKOUT REF N  the one-paragraph refusal: the checkout, how many tool files differ, the fix.
stale_tools() {
  local checkout="$1" ref="$2"; shift 2
  local base
  base="$(git -C "$checkout" merge-base HEAD "$ref" 2>/dev/null)" || return 0
  git -C "$checkout" diff --name-only "$base" "$ref" -- "$@" 2>/dev/null
}

stale_tools_refusal() {
  local checkout="$1" ref="$2" count="$3"
  echo "stale landing tools: $checkout ($(git -C "$checkout" rev-parse --short HEAD 2>/dev/null)) lacks $count tool file(s) that $ref changed;"
  echo "  this run would use the old ones. Run it from a checkout at $ref, e.g. git -C $checkout checkout --detach $ref"
  echo "  (or merge $ref into the branch), then start again. --allow-stale-tools runs anyway and says so in the log."
}
