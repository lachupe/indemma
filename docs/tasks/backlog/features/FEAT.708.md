---
id: "FEAT.708"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Tests"
verification: {"test": "tests/test_rehearsal.py: the made-up map runs every step without Godot twice, the second run makes nothing and gives the same bytes, one edit equals a cold run, three planted faults stop it naming the step"}
worker_size: "large"
topic_plan: "docs/plan/bake-track.md"
fast_check: "python3 -m unittest tests.test_rehearsal"
deep_check: "tools/preflight.sh before the next bake package runs the rehearsal and prints its time and memory"
implementers: ["Tests", "fea6116c-d17f-5648-b5c1-8cdff82eab75"]
stage: "handed-over"
branch: "feat/708-rehearsal-bake-1222"
worktree: "mume3d-testreview-rev"
stage_note: "@ ef7c192829ea2eef9d39611703655266e24f6335; review-708.md LAND AFTER FIXES, all three blockers mended; open: time target, two code trees on real tiles"
assignment: {"session": "fea6116c-d17f-5648-b5c1-8cdff82eab75", "name": "Tests", "machine": "archalpha", "worktree": "mume3d-testreview-rev", "branch": "feat/708-rehearsal-bake-1222", "started": "2026-12-22T02:30:03Z"}
---

# FEAT.708 — Rehearsal bake: every step on a made-up map, twice, before a real bake
## Goal and scope

Request: the user, 2026-12-21: "Review all tests in the project ... Since bake does so much - does it make sense to test more in a prebake? ... Optimize, retire, find uncovered places (check bugreports from before)". Found by that review.
Outcome: the bake's real steps, with the real code, run on one made-up map of a few rooms before a bake package starts, twice. A step that crashes, bakes again what it kept, or writes other bytes the second time is said in about a minute, not after 12 to 138 minutes of a real bake. Also: old and new code on a few real tiles, with how much differs (asked by the bake review of the same day).
Depends on: none. Branch tools/test-review-1221 brings `tests/cave_shell_table.py` (two made-up caves, real step command) as a start.
Constraints: ADR 0140 (one builder: the rehearsal writes only a scratch folder), ADR 0021 (no golden bytes of today's world), ADR 0421.

Fact and owner: none new; every fact keeps its owner, the rehearsal only runs the steps

## Acceptance

- Every step of `bake/recipe.py` that needs no Godot runs on the made-up map; the steps left out are named with the reason.
- The second run bakes nothing and gives the same bytes.
- A planted NameError, a changed call arity and a missing field in one step each stop it, naming the step.
- `tools/preflight.sh` runs it when `bake/needs.py` says a bake follows; time and memory are in its line. Target: under two minutes on arch.
- Given two code trees and a list of real tiles it says which pieces differ and by how much.

## Validation

`tests/test_rehearsal.py` (test only, no picture: nothing changes in the game): the made-up map twice, then one edit against a cold run, and the three planted faults; `tools/preflight.sh --dry-run`; quick gate.

## Decisions and evidence

Agreed with the Bake session, 2026-12-22 (board 985ab3e06d43): this stands before the bake's change detection is made quieter; Tests builds it, Bake reviews it. Bake also brings a compare of a kept and a fresh bake on the real map, read-only on the store, first in the package that takes PERF.166 (land mask).

Of 89 bake-step failures on record since the logs begin, 30 are plain crashes in steps 5, 7 and 7s (storage/test-review-1221/ADVICE.md section 0). The bake review (storage/bake-review-1221/REVIEW.md) counts 12 bakes that died in a step after 12 to 138 minutes.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing yet
Validation: none
Next action: the user or the coordinator orders it; no worker is started from the review
Blockers / unverified: none

## Third run: an edit (Bake session, 2026-12-22)

Rule 3.7 of docs/contracts/bake-rules.md: one edit on a kept store leaves the same pieces, byte for byte, as a cold run of the edited map. A third run of the rehearsal can prove it for every step at once: a moved room, a changed exit, a removed room. Read test by test on 2026-12-22, these steps have no such proof of their own: 6e, 6c, 7p, 7c, 7s, 8i, 8t, 8tp, 8c. Their tests count what was made again, or there is none. When the third run stands, its branch takes line 3.7 out of part 10 of the page.

## What is still open (Tests, 2026-12-22)

The branch lands with the 13:00 package. Two lines of the acceptance are NOT met, so this ticket stays open after the landing:

1. Under two minutes. Measured whole runs on the test machine: 202 s (283 s of processor, the best so far), 352 to 537 s at load 18 to 27. The longest path is `first`, then `edited`: about 152 s of processor. Known waste: `code_ran.source_cache()` lives in one process, so every step process parses the bake's sources again (about 11 of step 5's 25 s in a profile; a real bake pays it too).
2. Two code trees on a list of real tiles, saying which pieces differ and by how much. Not begun, by order. A trap found on the way: pieces hold absolute paths (`solve_regions.*.window`, `land_keep.*`, `verify_land_verdict`, `land_snapshot`), so two trees at different paths differ everywhere. The rehearsal mounts every side at one path (`driver()`), which the compare needs too.

Notes: `<storage>/test-review-1221/work/rehearsal-708.md`. Two faults of the tool have their own ticket, FIX.1482. Until that is fixed, any kept or red rehearsal in the same `--out` folder removes the one kept before.
