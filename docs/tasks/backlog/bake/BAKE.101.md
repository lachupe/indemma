---
id: "BAKE.101"
kind: "bake"
status: "open"
priority: "P2"
area: "perf"
renamed_from: ["PERF.175"]
owner: "unassigned"
verification: {}
---

# BAKE.101 — The world upload sends all 383 MB, even when 32 bytes changed
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "can the step [...] only recalculate what is required. Then check ITSELF what really changed from the
LAST bake. And produce an output for only changed pieces".
Outcome: step 12 (the world's upload) sends what GitHub lacks. A bake that changes one file sends that file, a bake that changes none sends nothing.

Cause, in `tools/store_check.py`:
1. The world commit has no parent, on purpose: "the land a release replaces leaves the store's history" (the user, 2026-10-29). Git leaves out of a push only what
   stands in the parents of the new commit, so it packs everything.
2. The pack's folder is named after its content, so the name changes each time, and git's quick walk (`pack.useSparse`) compares only folders of the same name.
3. The pack's list holds the sum of `data/world/manifest.json`, and that holds every step's code sums. So any code change makes "another world" of equal files.
   Nothing reads that field back.

Depends on: none. Related: FIX.671, FIX.686, FIX.788, FIX.791 and FIX.853 (the order of this push, `world` and `world-prev`), BAKE.109 (the step's seconds in a table).
Constraints: the user's rule of 2026-10-29 stays: the branch holds one commit without a parent. GitHub holds the world before `main` names it.
Not in scope: sending in the background beside the verify, and files named by their own sum in place of git (both in the notes).

Fact and owner: the store's record `data/store.json`; no owner changes.

## Acceptance

- After a bake that changes one file, the push sends about that file: 29 MB in the case of rt030, not 383.
- A bake that changes no file sends nothing.
- The branch `world` holds one commit without a parent, and `world-prev` the world main names, as today.

## Validation

Fast: `tests/test_store_check.py`, a push between two local repositories: count the objects that arrive for one changed file and for none.
Deeper: the seconds and bytes of step 12 in the next bake.

## Decisions and evidence

- Measured since 2026-12-14: 49 uploads, 69.5 minutes, median 78 s. The seconds do not follow the change: 86 and 94 s for none, 82 s for 10.7 MB, 76 s for 401 MB.
  Of 73 s in rt030 (32 bytes changed) 64.6 went into packing and sending.
- What git packs for rt030's push (counted with `git pack-objects`, not sent):

| How | Bytes |
|---|---|
| as today, and also with the old commit named as a parent | 383,529,155 |
| the old commit named as a parent, `pack.useSparse=false` | 29,027,286 |
| git's rule for shallow clones (`--shallow`) | 29,027,286 |

- Proposal: name the parent for the packing only (a graft file), so that the commit that is sent still has none. Git calls graft files deprecated; a small shallow
  clone for the world is the second way. The push itself was not tried.
- Gain, calculated: about 40 s a bake on average, 58 s for a small edit.
- Notes: `<storage>/bake-review-1221/steps/12.md`.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a fresh reader checks the record (ADR 0371), then build
Blockers / unverified: whether GitHub accepts such a pack was not tried

## Note 2026-12-25

Measured again on two bakes whose worlds the store still holds: 344 of 410 MB changed (12-23 23:47) and 506 of 518 MB (12-25 17:37). git packs 491.9 MB as today and 483.0 MB with the parent named for the packing (graft file, `pack.useSparse=false`), 16-19 s of processor either way. So for a package with several branches the gain is 2-16 % of the bytes, not the 40 s of 2026-12-21; it stays large only for a small edit. Later than the steps that compute. What would save the whole step: sending beside the verify and turning the branches last.
