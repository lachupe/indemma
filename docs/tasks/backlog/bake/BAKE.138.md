---
id: "BAKE.138"
kind: "bake"
status: "done"
priority: "P1"
area: "fix"
renamed_from: ["FIX.1003"]
owner: "unassigned"
verification: {"scenario": "The branch's own tests and proof named in this record pass on current main"}
topic_plan: "self"
fast_check: "the tests named in this record"
deep_check: "one bake or live check named in this record"
implementers: ["01ab0d71-576f-5153-9bbd-647eddb114b5"]
landed: "20c47b71bee3 2026-12-16"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.138 — The bake's task cache is keyed by the checkout folder: every new worktree rebuilds the cave shell
## Goal and scope

The cave shell keeps each storey's task results in a shared store (`bake/call_cache.py` TaskStore, opened by
`bake/cave_shell/step.py` open_store()), so a bake that changes no cave bakes none again. Its key held the checkout's
folder, and the files a task read were recorded by their full path. Every package, preview and proof bakes in its own
worktree, so each one missed every entry: the shell rebuilt all 3,111 tasks (about 200 s a bake, plus the wait in
side_pieces.after_planes) and the store folder held 13 identical sets, one per worktree. The folder adds nothing: a
task's inputs are already proven by content (the named files by sha, every opened file by sha).

Owned path: `bake/call_cache.py` TaskStore. Diagnosis: `<storage>/bake-model/switch/CAVE-SHELL-COLD.md`.

Fact and owner: none (a cache of results; it decides no fact of the world).

## Acceptance

- A bake in a second worktree on the same bytes reads back the cave shell's tasks ("3111 tasks read back from the
  store, 0 baked" in step7.log) from the entries a bake in another worktree wrote.
- An entry still misses when any file a task read, a named file or the code differs (tests/test_call_cache.py
  TaskStorePortableTest).

## Validation

`python3 -m unittest tests.test_call_cache` and the test_cave_shell* modules; quick gate. The cross-worktree read back
in a real bake is the coordinator's.

## Decisions and evidence

- TaskStore key: the checkout folder dropped; the named files keyed by their path relative to the checkout plus sha;
  opened files recorded relative to the checkout when under it (absolute otherwise) and resolved against the asking
  checkout in load(). The code key, Python, numpy and pickle versions stay.
- `call_cache.kept` (side and coarse plans) keeps the checkout in its key: its calls read data files at import or
  through per-process caches that the open() record cannot see (bake/grid.py:71-72 bake.json at import,
  bake/common.py:22 terrain_kinds.json at import, bake/lexicon.py:26-29 landform_words.json in an lru_cache). Making
  it portable needs those named first, as the cave shell's IMPORT_READS does; not in this fix.

## Handoff / resume

Updated: 2026-12-08 CET
Commit: fix/task-store-portable
Implemented: TaskStore keyed by content and checkout-relative paths; contract test.
Validation: see the commit.
Next action: a bake in a second worktree to confirm the read back.
Blockers / unverified: the real bake across worktrees.

## Branch review 2026-12-16

Branch origin/fix/task-store-portable (reviewed 2026-12-16): (one commit, 98202d68ad, 3 files) TaskStore keys by path-in-checkout + sha instead of realpath(CHECKOUT) (in_checkout()/from_checkout(), tests TaskStorePortableTest); this record came with the branch. Not on main: bake/shared/call_cache.py:194 still digests realpath(CHECKOUT) (the file moved from bake/call_cache.py, so port by hand: about 50 lines plus its test, bump the key version "tasks 2" so old entries drop); worth landing, saves about 200 s per package bake.

## Slice 2026-12-16 (branch fix/1003-task-store-1216, from origin/fix/task-store-portable)

Ported onto bake/shared/call_cache.py: TaskStore's base key holds no checkout folder (key version "tasks 3", so the old
entries drop); the named files go by their path in the checkout plus sha, the files a task opened are saved by
call_cache.in_checkout() and load() resolves them in the asking checkout (from_checkout()) before the sums are checked and
handed to code_ran. The code a task ran was already named by its path in the project (bake/shared/code_ran.py), so it
needed no change. kept() keeps the checkout in its key, as decided above. Tests: tests/test_call_cache.py
TaskStorePortableTest. Left: the coordinator's bake in a second worktree reads back the cave shell's tasks.

## Left open by the review 2026-12-22

The unit tests are right. Missing: acceptance 1, one step7k.log from a second worktree that says the cave shell's tasks were read back; all kept bake logs come from one worktree. (Orga reviewer subsession; <storage>/orga-audit-1221/review-30.md)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
