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
#     stamp release step 10 writes when verify passes): nothing sent, exit 2, and the package stops; it must not land the world
#     as fresh. The line names the rerun of the verify.
#   - anything else sends nothing (exit 0): published already (1), not one world (3: a stale grid, another bake's files), or an
#     input changed: bake/stale.py plans the recovery, and calls a world whose grid is not
#     the one its world.json names stale.
# The last line says what was done.
set -uo pipefail
cd "$(dirname "$0")/.."
name="${1:?usage: tools/publish_pending.sh NAME}"
line="$(python3 tools/store_check.py world-pending 2>&1)"; pending=$?
case "$pending" in
  1) echo "publish: nothing to send ($line)"; exit 0 ;;
  0) ;;
  4) echo "publish: not sent, and the package stops: data/world is $line" >&2; exit 2 ;;
  *) echo "publish: not sent: data/world is $line; bake/stale.py plans the bake"; exit 0 ;;
esac
held_map="$(python3 tools/store_paths.py map 2>/dev/null)"
if ! why="$(python3 bake/stale.py ${held_map:+--map "$held_map"} 2>&1)"; then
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
