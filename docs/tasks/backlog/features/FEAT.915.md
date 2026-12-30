---
id: "FEAT.915"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A pull into an empty checkout gives the baked world data/store.json names from its release file, every sha256 right, and a second push leaves the first file unchanged"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_store_check tests.test_store_upload tests.test_release_app_data"
deep_check: "An already baked world packed, pushed to a local stand-in and pulled into an empty checkout, sha256 compared"
---

# FEAT.915 — Keep every released baked world as a GitHub release file, not on the store branches world and world-prev
## Goal and scope

Request, the user, 2026-12-30, on the proposal in FIX.2397 to keep the baked worlds as GitHub release files instead of store branches: "Agree to
release files. This is a product. Why teo files two? Each til3 new one right" (typed on a phone; read as: why two files? each time a new
one, right?)
Outcome: every baked world that lands becomes a new file of its own on a GitHub release of the private store repository. No bake
overwrites another. The branches `world` and `world-prev` are no longer needed, and git no longer carries the baked worlds.
Depends on: none to build. Best switched together with the new store repository (FIX.2397, "Switch to the new repository").
Constraints: this replaces the user's decision of 2026-10-29 (the baked world on the branch `world`, one commit without parent): write an ADR with
the implementation. A checkout gets the same files with the same sha256 as today. The store and its releases stay private.

Fact and owner: `tools/facts.py who world` before building; the owner of publishing the world is `tools/store_check.py` today.

## Why two are kept today, and why that ends

A branch holds one bake, and the next push replaces it. A bake is pushed before its package lands. If that package never lands, main still needs the
bake before it, so that one moves to `world-prev` (FIX.791, FIX.853). As separate files nothing is replaced, so there is no "previous" one.

## Acceptance

- A push of a new bake adds one file named after its content; no earlier file changes.
- A pull into an empty checkout gives the baked world of the version `data/store.json` names, every file's sha256 as in its manifest. The same for a
  release tag whose bake is kept.
- A missing, cut-off or changed file is named and the pull fails; nothing is left out without a word.
- A package that never lands leaves main's own bake available.
- The bake of a published game release is never removed by a tool.

## Validation

Tests with a local stand-in for GitHub's release files, never the real one: push, pull, missing file, wrong bytes, a push cut off half-way.
Existing: `tests/test_store_check.py`, `tests/test_store_upload.py`, `tests/test_release_app_data.py`. No bake: an already baked world is packed and
pulled back.

## Decisions and evidence

- Decided, the user, 2026-12-30: release files, a new one each time (quote above).
- Measured 2026-12-30: one bake is 67 files, 552 MB; as one zstd archive (level 6) 526 MB, under GitHub's 2 GiB limit for one file.
- 156 different bakes landed on main in the 30 days before. Keeping every one is about 80 GB a month. GitHub documents no limit on the total size of
  release files, and at most 1000 files on one release.
- 3 of the 16 tags `v*` still have their baked world in the store clone on arch; for the other 13 it is gone there.
- Which bakes stay: those of published game releases for good; of the others those that main or an open branch names, and the last few. Proposed by the
  session "Repository sizes"; the user, 2026-12-30: "I guess we should go with your general plan too" (read as agreement to this as well).
- Precedent for files on a draft release: `tools/release/native_store.py` (`ci-native`).
- Code that knows the branches: `tools/store_check.py`, `tools/store_upload.py`, `tools/feed_backfill.py`, `tools/release/macapp/app_data.py`,
  `tools/land.sh` (upload-world, verify-record, world-pending), `tools/publish_pending.sh`.

## Handoff / resume

Updated: 2026-12-30
Commit: none; decided and measured, nothing built.
Next action: the plan and the ADR, then the build.
Blockers / unverified: how many "the last few" are; the plan proposes a number.
