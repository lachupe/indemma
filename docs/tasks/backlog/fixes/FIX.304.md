---
id: "FIX.304"
kind: "fix"
status: "done"
priority: "P2"
area: "bake"
legacy_id: "FIX.304"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.304 — BAKE.4: a stamp-resume hit gives the same surface as a miss; the mountains' field one cached step
## Goal and scope

Draft BAKE.4 of the 2026-10-28 review (umbrella FEAT.133; `mume3d-knowledge/proposals/review-2026-10-28/bake/tickets.md`).
`fine_stamp()` wrote `solved["sea_water"]` and `solved["mountain"]` as side effects; the `--surface-resume` hit restored
only `mountain`, so a hit gave the surface an empty sea-water set. Latent because the stage-2 stamp key always missed:
`in_spaces`, a set restored from stage 1's land snapshot, iterates in another order (173 of 1005 sets in a release ctx.pkl
do), so its pickle and the key changed.

Fixed on `fix/bake4-resume-parity` (4853a7b61):
1. `fine_stamp` reads only `STAMP_READS` of `solved`, never writes it, returns what it adds under `state["solved"]`;
   `fine_stage` merges it in one line for a hit and a miss.
2. Resume keys are canonical (a set by its members, an array by dtype, shape and bytes), built part by part; each entry
   keeps its parts, and a miss logs which parts changed. VERSION bumped (old entries miss once).
3. The stamp key holds a whitelist instead of `run_only`.
4. The mountains' field is cached by its inputs under `<storage>/cache/bake-mountain` (3 entries, ~105 MB each for the
   world; `MUME_BAKE_MOUNTAIN_CACHE=off`).

## Acceptance

- Contract test (`tests/test_bake_speedups.py` StampResume): a hit's `surface_stage` arguments, `solved` and return equal
  a miss's (fails on the old code); an otherwise-ordered set still hits; `fine_stamp` leaves `solved` untouched and reads
  only `STAMP_READS`; the cached field equals `build()`'s.
- Open: in one release trial, stage 2 logs both "read back" lines, `MountainField.build` runs 0 times in stage 2, the
  trial is EQUAL to main by `compare.py`, and the time saved (about 50-100 s expected) is recorded.

## Validation

test_bake_speedups 15 and test_world_bake 61 pass; seven more bake modules 72 pass, 7 skipped; quick gate PASSED 147 s.

## Decisions and evidence

From the review's bake slice and refuter; re-checked on main 32aedfede with a synthetic reproduction (miss
`sea_water == ['5']`, hit none).

## Handoff / resume

Updated: 2026-10-28 CET
Commit: fix/bake4-resume-parity
Implemented: as above
Validation: unit and contract tests, quick gate; no release trial
Next action: the release trial named under Acceptance, with the next release bake
Blockers / unverified: the trial
Proposed TODO / changelog text: BAKE.4: a resumed release bake hands the surface the same state as a fresh one; the mountains' field is cached
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed (TS-8 / bake gate records)
