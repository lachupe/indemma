---
id: "FIX.680"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: bf3b60a26 (2026-11-28) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.680 — Keep release snapshots and their parent chains through pruning

Type: task
Depends on: none
Rollout: [Batch recovery](../../batch-resume/spec.md)

## Goal and scope

Reproduce how a kept release loses a stage run or one of its linked parents. Fix retention in the existing snapshot and release-keep paths. `bake/stale.py plan` remains the authority on where to restart.

## Acceptance

- A reference from verified release state or the active release survives pruning, including every intermediate run needed to resolve its stage links.
- An unrelated old run is still reclaimed. Missing or corrupt snapshots still trigger the existing conservative plan.
- With a change first affecting planes and all required outputs present, pruning preserves the same `planes` restart as the unpruned fixture.

## Validation

Extend `tests/test_bake_snapshots.py` and the existing planner fixtures with distinct stage-one and stage-two runs, links across multiple generations, and the `state.json.running` transition. Use disposable directories.

## Decisions and evidence

`s1128c` reported both kept runs gone. The former stage-one directory was absent and the stage-two links for read, fit, solve and land were dangling. The release took 38m42s. Its code changes also affected planes, so the timing alone cannot measure the cost of pruning.

Root cause (2026-11-28, Orga reshape): two gaps in `bake/snapshots.py prune`, run by `world_bake.py` after every snapshot run.
1. It followed each link to its final target (`realpath`), so a run in the middle of a chain was not protected. In keep
   `20261126-025607.HRKg`, `054239-release-land` (s1128a, `--from-stage planes` on `223622`) owned only `planes`; its read..write
   were links. s1128b's runs `080144-release-land` and `054807`/`080644-release-world` linked through it. When s1128b's stage 2
   pruned at 08:23, `054239` was outside the newest three and not seen as needed, so it was removed and the links of both runs the
   new `state.json` named dangled. s1128c's plan then said "the kept stage1/stage2 run is gone" and rebuilt both stages in full.
2. It protected only the newest `BAKE_SNAPSHOT_KEEP` runs and what they link to, never the runs `state.json` (or, during a
   release, `state.json.running`) names: at 11:43 it pruned `080144`, the stage-one run `state.json.running` named.
Fix: prune protects the newest runs and the runs both state files name, plus every run reached from them, link by link. Tests:
`tests/test_bake_snapshots.py` (chain, state files, running transition) and `tests/test_bake_stale.py PrunedKeep` (the same
`planes` restart after pruning; a broken chain still plans `full`).
`bake/snapshots.py` joins `manifest.NO_BYTES` (decided by the coordinator, 2026-11-28): it shapes no baked byte, so an edit of it
starts no stage; the landing that carries this pays one full bake for the key change, in a batched package.

## Handoff / resume

Start with the failing fixture and identify which cleanup path removes a reference.
