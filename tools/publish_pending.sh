#!/usr/bin/env bash
# FIX.671: publish a verified world whose store push failed, before anything syncs data/world from the store.
#
#   tools/publish_pending.sh NAME        (tools/land_package.sh --resume NAME runs it before its sync)
#
# A release verifies data/world, then pushes the world pack (bake/release.sh step 11). When that push fails (a GitHub timeout,
# s1127b), data/world holds the verified world and data/store.json still names main's older pack; a sync then pulls the older pack
# under the new world.json. Here, in the checkout's root, on the package's branch:
#   - tools/store.sh world-pending 0 (data/world is one verified world the record lacks) and bake/stale.py fresh (the merged tree
#     still holds that world's inputs): tools/store.sh push --take-mine --only=world (it sends the pack, or, where GitHub took the
#     earlier push, only records it), then one commit of data/store.json. Exit 1 when the push fails again: nothing else moved.
#     Exit 3 when the record's git add or commit fails (the push went out; data/world is kept).
#   - one world no passed verify stamped (4, FIX.686: no data/world/verified.json naming its manifest, world.json and the verifier's code, the
#     stamp release step 10 writes when verify passes). It must never land as fresh. FIX.852 (the doors package: verify failed, the fix
#     branch merged, the resume stopped here and the verify was run by hand): when bake/stale.py says an input changed (1), nothing is
#     sent and land.sh --bake bakes the stale stages and verifies; else the release verify runs here (bake/release.sh --run --no-found
#     --no-push --from=10: the verify and its stamp) and a verified world goes on to the push below. A verify that fails again
#     sends nothing, exit 2, and the package stops.
#   - anything else sends nothing (exit 0): published already (1), not one world (3: a stale grid, another bake's files, or a
#     release that failed part way through its world bake), or an input changed: bake/stale.py plans the recovery, and calls a world
#     whose grid is not the one its world.json names stale; the release continues the failed release's kept stages (FIX.880).
# The last line says what was done.
set -uo pipefail
cd "$(dirname "$0")/.."
name="${1:?usage: tools/publish_pending.sh NAME}"
held_map="$(python3 tools/store_paths.py map 2>/dev/null)"
stale() { why="$(python3 bake/stale.py ${held_map:+--map "$held_map"} 2>&1)"; fresh=$?; }
line="$(python3 tools/store_check.py world-pending 2>&1)"; pending=$?
if (( pending == 4 )); then
  stale
  if (( fresh == 1 )); then
    echo "publish: not sent: data/world is $line; an input changed since (${why%%$'\n'*}): land.sh --bake bakes the stale stages and verifies"
    exit 0
  fi
  # --no-keep: the verify bakes nothing, so no keep folder is made for it (it would push a release's keep out of the newest two)
  echo "publish: data/world is $line; its inputs unchanged: the release verify here (bake/release.sh --run --no-found --no-push --no-keep --from=10)"
  bake/release.sh --run --no-found --no-push --no-keep --from=10 9>&-
  verified=$?
  if (( verified != 0 )); then
    # 1 is the verify failing; any other code (5 usage, 75 refused beside a package) is not, and is named
    why="the release verify failed again on data/world (above)"
    (( verified == 1 )) || why="bake/release.sh exit $verified, not a verify result (above)"
    echo "publish: not sent, and the package stops: $why" >&2; exit 2
  fi
  line="$(python3 tools/store_check.py world-pending 2>&1)"; pending=$?
  (( pending != 4 )) || { echo "publish: not sent, and the package stops: data/world is $line after its verify" >&2; exit 2; }
fi
case "$pending" in
  1) echo "publish: nothing to send ($line)"; exit 0 ;;
  0) ;;
  *) echo "publish: not sent: data/world is $line; bake/stale.py plans the bake"; exit 0 ;;
esac
stale
if (( fresh != 0 )); then
  echo "publish: not sent: an input changed since the verified world ($why); bake/stale.py plans the bake"; exit 0
fi
echo "publish: $line: tools/store.sh push --take-mine --only=world"
tools/store.sh push --take-mine --only=world || { echo "publish: the push failed again; data/world is kept" >&2; exit 1; }
git add data/store.json || { echo "publish: sent, but git add data/store.json failed; data/world is kept" >&2; exit 3; }
if git diff --cached --quiet -- data/store.json; then
  echo "publish: sent; data/store.json unchanged"
elif git -c user.email=lachupe@gmail.com commit -q -m "Store record of package $name's verified world (resumed push, FIX.671)" -- data/store.json; then
  echo "publish: sent; data/store.json committed"
else
  echo "publish: sent, but the commit of data/store.json failed; data/world is kept" >&2; exit 3
fi
