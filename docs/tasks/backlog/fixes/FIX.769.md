---
id: "FIX.769"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.769 — store.sh pull leaves files a new pack version dropped: take them away (kept set first)
## Goal and scope

(Provisional; file after RENAME DONE.) 2026-12-01: FEAT.399b's store push (f15e2214) removed 772 kit files; older checkouts kept
them on disk because pull only places and removes against the current manifest. test_release_closure went red in every older
release checkout (139 pack files not in the release set). Worked around by moving them aside (<storage>/tmp/move-deleted-kits.py,
<storage>/tmp/kits-deleted-leftovers/). Fix: pull takes away files the previous pack version named and the new one lacks (into the
dated kept set first). Owner: Release build.

The plan (Release build, 2026-12-01):

## Why it happens (tools/store_check.py, read on main 2026-12-01)

`pull_packs()` walks the NEW manifest only: it writes files whose bytes differ and, through `take_away_outside()`,
removes files of the new manifest that the release set does not hold (a release checkout). A file the PREVIOUS pack
version had and the new manifest no longer names is in neither set, so it stays on disk. FEAT.399b's store push
(f15e2214, 772 files) left 139 such files in every older release checkout (e.g. assets/items/icons/Arrow_Golden.png),
and tests/test_release_closure.py then reports "139 pack files ... not in the release set".

## Fix: one rule in pull, not a cleanup script

"A file under a pack's folder that this machine got from the store, and that the pack's current version no longer
names, is taken away at pull, after a copy into the dated kept set."

1. **Know what pull placed.** `pull_packs()` writes, per checkout, the manifests it placed: `{pack: {store commit or
   manifest sha, files: {path: sha256}}}` to a state file outside git (beside the Sums cache, e.g.
   `<git common dir or .godot>/store-placed.json`; the same place for every worktree of one checkout is wrong - per
   worktree, since each holds its own files). Written after a pull succeeds.
2. **At the next pull, per pack:** `dropped = previous_placed[pack].files - new_manifest.files`. For each dropped path
   that exists on disk, is not git-tracked, and whose sha256 equals what pull placed (or any version the store's
   history has for that path): take it away. A file whose bytes differ (this machine's own work) is LEFT and named,
   exactly as `take_away_outside()` does today ("a file that differs ... is left and named").
3. **Copy first:** every file to be taken away goes through `keep_previous(root, files, 'before-pull')` in the same
   dated set as the replaced files, so `tools/store.sh restore <set>` puts them back.
4. **No state yet (first pull after the fix, or a fresh clone):** fall back to the store's history of that pack's
   manifest: the union of `{path: sha256}` over the last N versions of `<store>.json` in the store repository
   (git log of that file; N = 50 or since the oldest record any checkout could hold). Remove only paths whose bytes
   match one of those versions. This also cleans today's 139 leftovers without the side script.
5. **The world pack** is excluded (it has its own coherent-set keep and the world branch); `outside` handling stays.
6. **Output:** one line per pull, "took away N files the packs' new versions dropped (kept in <set>)", and the
   left-and-named list.

## Tests (tests/test_store_check.py, temporary store repo as the existing tests build it)

- A pack version 1 with files a, b; pull; version 2 with a only; pull -> b is gone, b is in the kept set, restore puts
  it back.
- b changed locally before the second pull -> b stays and is named.
- b tracked by git (a pack folder file in git) -> untouched.
- No state file, b on disk, the store history has version 1 -> b is taken away (the fallback).
- A release checkout: b outside the release set and dropped -> taken away once, not twice.
- The world pack: never touched by this rule.

## After it lands

- Remove the side script (<storage>/tmp/move-deleted-kits.py) and, after a look, the moved-aside leftovers
  (<storage>/tmp/kits-deleted-leftovers/), or restore-and-pull to prove the rule on them.
- tools/store.sh check: say "N files the current packs dropped are still here (pull takes them away)" instead of the
  closure test being the first to notice.

Size: small-medium (one function, a state file, five tests). No bake. Gate: quick gate (python). Owner: Release build.


## Acceptance

- A pull after a pack version dropped files takes them away (copied into the dated kept set first); local changes are
  left and named; the world pack is untouched.
- tests/test_release_closure.py stays green in an older release checkout after such a store push.

## Validation

tests/test_store_check.py (the cases above), quick gate; a real pull in an older checkout that still holds the 139
leftovers (restored from <storage>/tmp/kits-deleted-leftovers/).

## Decisions and evidence

- Worker (FIX.769 build), 2026-12-01, reversible: the record of what pull placed lives in the checkout's own git dir
  (`git rev-parse --absolute-git-dir`/store-placed.json; a worktree's own, beside release_set's store-set): per worktree,
  since each holds its own files; outside git; not .godot, which the cleanup deletes. A folder that is not the top of a
  git checkout keeps no record (the history alone decides), so a scratch tree never writes into a parent repository.
- Worker, reversible: the history fallback reads every version of the pack's manifest the store holds (all branches),
  not the last 50: all 94 props versions are 61 MB read in 0.08 s, and f15e2214 is the newest props version. It is
  also consulted when a record exists (a file the record lacks but the store once had at that path is taken away);
  a file the store never had at that path is new here and stays.
- Worker, reversible: check names dropped files as a note, not a failure (exit stays 0): they are not files the
  records name.

- The Coordinator, 2026-12-01 (FEAT.399b landing): 139 stale files in every older checkout; moved aside by
  <storage>/tmp/move-deleted-kits.py. Owner: Release build.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: see the branch fix/pull-removes-dropped-pack-files
Implemented: tools/store_check.py: `dropped_files()` (the one rule), `store_history()` (every version of a pack's
manifest in the store's history, all branches, one `git cat-file --batch`), the per-checkout record of what pull
placed (`load_placed()`/`save_placed()`, `<the checkout's own git dir>/store-placed.json`), `pull_packs()` taking
dropped files away after `keep_previous()` (the same dated set as the replaced files) and removing the folders they
leave empty, and `pack_report()` noting "N files the current packs dropped are still here" (and no longer listing them
as "new here: push sends the pack"). Six tests in tests/test_store_check.py (class Packs).
Validation: tests/test_store_check.py + tests/test_release_set.py 80 passed. Real check in a scratch release-like
checkout (tools/ and bake/ copied, data/store.json with the items and creatures packs, MUME_STORE_SET=release, its own
MUME_STORAGE, `tools/store.sh pull --local` against the real store): the 139 leftovers of mume3d-landing copied in,
one of them edited; check named 138 dropped files; the first pull (no record: the store's history decided) took 138
away into a kept set and left and named the edited one; `tools/store.sh restore` put the 138 back with the same bytes;
a second pull (record present) took them away again. 2.3 s for the pull.
Next action: land. Then retire <storage>/tmp/move-deleted-kits.py; the moved-aside leftovers
(<storage>/tmp/kits-deleted-leftovers/) are now only copies the store's history holds: delete after a look.
Blockers / unverified: no pull in a real older checkout (not touched: other sessions' worktrees).
Closed/marked by the wide round 2026-12-03: tools/store_check.py store_history() :896, dropped_files() :931; tests/test_store_check.py passes on arch 2026-12-03; tool-only (ADR 0222). Status done.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/pull-removes-dropped-pack-files
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)
