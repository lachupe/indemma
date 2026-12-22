---
id: "FIX.327"
kind: "fix"
status: "done"
priority: "P1"
area: "review/bake"
legacy_id: "FIX.327"
owner: "unassigned"
closed: "2026-10-31"
---

# FIX.327 — BAKE.18 with BAKE.14 — store hygiene: the baked world on its own store branch, a push records only what it sent, one keeper of what a pull replaces
## Goal and scope

Drafts BAKE.18 and BAKE.14 of FEAT.133 (mume3d-knowledge `proposals/review-2026-10-28/bake/tickets.md`), with the user's
decision of 2026-10-29: **the baked world goes to its own branch in mume3d-store, overwritten by each release** (one commit,
force-pushed), so old land stops piling up in the store's history (7.3 GB, 4.4 GB of it old versions). Owned paths:
`tools/store_check.py`, `tools/store.sh`, `tests/test_store_check.py`, `.gitignore`, `docs/setup.md`,
`docs/manual/store-and-machine.md`.

## Done (branch fix/bake18-store-world-branch)

- **The world branch.** `push` writes the world pack (the bake's outputs and now the grid `height_fine.bin`, one carrier) as
  one commit with no parent, `packs/world-<id8>/` and its manifest, and force-pushes it to the store's branch `world`
  (`send_world()`, plumbing on a temporary index: the store checkout's working tree and `main` are not touched). It is sent
  only where the branch holds no bake, the one this checkout's record names, or the record is from before the branch;
  a release another branch pushed stops the push. The same push removes `packs/world-*` and `world/height_fine-*` from
  the main tree (`drop_world_from_main()`; the main branch's history keeps them until the cleanup). `pull` fetches the
  branch (forced, into `refs/remotes/origin/world`) and puts the pack from the record's commit, else from the branch where
  it holds the same manifest; a record whose release a later one replaced is told so. `check` names the branch's
  release against the record's and world.json's grid against the pack's (`world_notes()`); a contract test runs it.
- **A push records only what it sent** (BAKE.18 point 1): `write_record(sent=...)` keeps every other entry as the file had
  it; `record` alone takes a pack only where the store holds this checkout's version as its one current one (the main
  tree's, the world branch's). The conflict advice names the world branch, not "the side world.json keeps".
- **Packs carry an input stamp**: the world pack's manifest header has `inputs`, the sha256 of the bake's manifest
  (data/world/manifest.json: inputs and code).
- **One keeper** (BAKE.14 point 2): `keep_previous()` copies what a pull replaces into one dated set under
  `storage/store-kept/` (the whole world pack where any of its files changes; of the other packs a file newer than the
  store's, as before), the last `KEEP_PREVIOUS` (3) kept; `tools/store.sh restore [NAME]` lists or restores a set whole;
  `check` lists the sets and the old `*.before-pull` leftovers. `write_copy()`, `put(keep=)`, the grid's placement,
  `prune_grids()`/`KEEP_GRIDS` and `prune_world_packs()`/`KEEP_BAKES` are deleted (prune by refs, point 3, is moot:
  the branch holds one bake).
- `bake/manifest.py` (lane A's file, two lines): `height_fine.bin` is kept "world", a file of the world pack; the
  "grid" kind is gone.
- A record from before the branch still reads (its world pack from the main tree or history, its grid as
  `world/height_fine-<sha8>.bin`): only until the release that moves the world lands on every branch; then delete that path.

## Follow-up: world-prev (2026-10-29, branch fix/store-world-prev)

The risk the first round named: release.sh step 10 pushes before landing, so a release from a branch that never lands
replaced main's land on GitHub. Now `send_world()` moves the release it replaces to the store branch `world-prev` in the
same atomic push; `fetch_world()` fetches both (and drops a local ref GitHub lacks); `world_rev()` reads a record's world
from its commit, `world`, or `world-prev`. Main's next release after a dropped one stops with the conflict and names
`--take-mine`. At most two bakes on GitHub. Tests: test_a_release_that_never_lands_leaves_main_its_land (a fresh clone
after GitHub-style pruning pulls main's land from world-prev); the release test now rotates three releases. Chosen over
"release.sh pushes only from a tree about to land": that needs release.sh (lane A) to know the landing, and a landing
can still fail after the push.

## Left

- **The store history cleanup: done 2026-10-29** (the user: "store history clean up - go for it", and to clean up fully, not only the world packs). The current world (world-62590902 with grid b6670af3) went to the `world` branch as `world-b85426a6`; the store's `main` is now today's tree only, five commits of under 1.5 GB (GitHub refused one 7 GB push), `4a457281`. The old history's bundle was deleted later the same day on the user's word (keep/ holds no git-history backups); main is now one commit, 71d10d59, and since the sources left for keep/ the store holds only release and runtime files. mume3d records from before 2026-10-29 name store commits that are gone: such an old checkout pulls by `tools/store.sh record` on a current tree. Other clones (the ThinkPad) reset to origin/main. GitHub frees the old objects in its own time.
- **Found while doing it:** `store.sh push --only world` from a checkout with no baked world dropped the world packs from main and sent nothing; harmless now (main holds none), but the push should stop instead.
- BAKE.18 point 2 (world.json names its own pack and grid sha, written by the bake): waits for BAKE.3's single final
  writer (world.json is a land file; stamping it after the bake makes found.json stale). Point 4 (arda/ read in place)
  waits for BAKE.7's `store_paths.arda()`. Point 5 (the animation libraries' input hash) not started.
- BAKE.14 point 1 (data/world split into outputs and hand inputs, exits.json out) is one decision with D7 (map knowledge
  layout), which awaits the user. Point 3 (baseline.sh scratch prune) is in bake/ (lane A).

## Acceptance

- `grep -n 'the side world.json keeps\|KEEP_GRIDS\|write_copy\|prune_world' tools/store_check.py` returns nothing.
- tests.test_store_check: a release replaces the world branch (one commit, no parent, no world in main's tree; a checkout
  on the replaced release is told and its push stops); a nature push from a checkout with an older data/world leaves the
  world entry unchanged; a pull keeps the replaced set and `restore` puts it back.

## Handoff / resume

Updated: 2026-10-29 (Europe)
Validation: tests.test_store_check + test_store_paths 72 tests OK (1 skipped: no world branch entry yet). Proof on a
scratch copy of the real store (a local bare clone in storage/tmp/store18, removed after): push --only=world made branch
`world` one commit (24 files: the manifest and 23, grid included, 85 MB), removed the 4 world packs and 4 grids from
main's tree; a second clone pulled the pack back from the branch (heights.json byte-identical), kept the 21 replaced
files as one set, `restore` put them back; a second release force-pushed one new commit with no parent, and after a gc
the first was gone. GitHub's store untouched (main d5d40e5e, no world branch).

Reconciled 2026-10-31 (arch agent): landed on main in a66cb1ea6 and 0b1e8d0ac; the acceptance grep on tools/store_check.py is empty, and the 2026-10-31 release bake used the world branch; status set to done.
