---
id: "FIX.305"
kind: "fix"
status: "done"
priority: "P2"
area: "tests"
legacy_id: "FIX.305"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.305 — TEST.2: float_smoke samples 1000 cut quads in the map tier; serial tests run first
## Goal and scope

Draft TEST.2 of the 2026-10-28 review (umbrella FEAT.134; `mume3d-knowledge/proposals/review-2026-10-28/tests/tickets.md`).
The map tier's long pole, `float_smoke`, hit its 601 s TIMEOUT on main: it drew all 18560 cut quads twice (untiled
78 s, tiled 373 s, 490 s alone).

Done on `fix/test2-float-smoke` (ced6e9a45):
- `--quads=N` takes about N quads spread evenly over the whole map (every k-th, start by `--seed`, default 19, so a red
  repeats); `--quads=0` is every quad as before.
- `tests/tiers.txt`: `float_smoke map timeout=600 -- --quads=1000` (106 s alone) and `float_smoke@full nightly timeout=1800`.
- `tests/run_all.sh`: serial tests start before the pool, not after it.
- A deliberate break (ring 0 vertices unsnapped, `ground_height.gd` `ring0_vertex(..., false)`) still fails three checks
  on the sample; restored.

Remaining:
- `instance_cache_smoke` independent of memory (fixed `MUME3D_ROOM_BUDGET_GB`, `follow_memory = false` but one named
  case), then drop `serial` from its tiers line.
- Delete `tools/spaces.gd` and `check_tool_on_made_up_map()` (41 s of `local_spaces_smoke`).
- A tiers test: every map-tier test above 300 s has a `timeout=` word and an `@full nightly` variant, or a reason.
- A Runner contract in `test_quick_gate.py`: a serial test starts first, the pool after it.
- `float_smoke@full` once at night.
- The tiled pass costs 4.8x the untiled one for identical off-counts (full map 22917 / 2575 before and after both):
  look at `drawn_tiled`; a runtime ticket if the cost is the product's.

For the user, not decided: `GATE_JOBS=` above 6 in `machine.conf` for `--record-main` and the verifier only
(`run_all.sh:26` "six at a time suits the 12-core machine (the user, 2026-10-01)", `quick_gate.sh:124` clamps to 6;
`GODOT_SLOTS=12`, 216 s of slot waits on the main map run; T.17e's thermal note).

## Acceptance

The map tier on main shows `float_smoke` under 120 s, with wall time and the three slowest tests in the record; the
remaining items above done or split.

## Validation

`godot_slot.sh run.sh --headless` alone: 106 s sampled against 490 s full; `tools/quick_gate.sh float_smoke` PASSED.

## Decisions and evidence

Review's tests slice and refuter; re-checked on main 32aedfede.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: fix/test2-float-smoke
Implemented: sampling, tiers lines, serial first
Validation: as above; not yet on a main map-tier run
Next action: the map tier on main after this batch; then the remaining items
Blockers / unverified: the GATE_JOBS question for the user
Proposed TODO / changelog text: TEST.2: float_smoke samples 1000 quads over the map in the map tier (106 s, was a 601 s timeout); the full run is nightly; serial tests start first
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed (TS-8 / bake gate records)
