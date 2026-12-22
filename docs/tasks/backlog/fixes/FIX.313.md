---
id: "FIX.313"
kind: "fix"
status: "done"
priority: "P0"
area: "bake/gates"
legacy_id: "FIX.313"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.313 — Batch fix/batch-2026-10-28: great_gates_smoke red on the combined trial, FIX.307's warp moves Moria's gate land, HS.56 to retune

## Accepted 2026-10-29

The user: "merge labels, signs and fixes". All of it was already on main (round-2 signs ef466bd35, the floor labels 9b32c84cd, the batch with FIX.312/313/315); accepted without a further look, closed.

## Triage 2026-10-29

Priority P1 -> P0 2026-10-29: red on main; every release bake waits. (planner, mume3d-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

Type: task. Depends on: FIX.307 (its warp change), fix/reds-gates-invariants (HS.56).

The batch branch **fix/batch-2026-10-28 @ 703454385** merges fix/reds-gates-invariants (closed-side banks never raise
a water room's held middle; HS.56 holds the land north of Moria's Threshold) and fix/fix307-warp-at-icon (FIX.307: the
warp anchors a displaced space at its icon).

Its combined trial `storage/tmp/batch-1028/trial` fails `tests/great_gates_smoke.gd`:
- "the stair climbs to the terrace's floor at its edge: head x 5805.19 (edge 5806.01)";
- "stands as wide as it was laid (9), not drawn wider: 10.00".

The gates fix alone was green on `storage/tmp/reds-e/trial`. FIX.307's warp moves Moria's gate land, so HS.56 (the
hand height held north of the Threshold) no longer sits where the gate's stair and terrace expect it: **retune HS.56
for the warped land**, do not loosen the gates check.

## Acceptance

- great_gates_smoke green on a new combined trial bake of the batch branch, the check unchanged.
- verify passes and the map tier runs once on that trial; height_invariants as FIX.312 leaves it.

## Validation

A combined trial bake with `--verify`; great_gates_smoke and the map tier on it.

## Decisions and evidence

- Coordinator hand-over `docs/tasks/thinkpad-queue/HANDOVER-2026-10-28.md` ("Branches not landed"): the reds-e land
  moves (Redhorn and Moria's Gate up to +8.9/-12.3) and FIX.307's anchor moves wait on the user's look before a
  release bake.
- Filed separately from FIX.307 because it is the two branches together that fail; FIX.307 links here.
- 2026-10-29, the cause (fix round on fix/batch-2026-10-28): not HS.56 nor the land. The marble stair is a laid model
  way (GroundWays.model_ends()); its foot was the Threshold's own end (end_of(), walked toward the room's middle by
  meet_floor() where the land at the edge point is off the floor), and the flight ran from the head to that foot. On the
  combined trial (FIX.307's warp moves the land under the gate) the foot stood 1.33 aside of the head: the flight 10.66
  degrees off square, its rotated box's corner 0.82 over the terrace's edge (head x 5805.19, edge 5806.01) and 10.0 wide
  (9 laid). The same mechanism as FIX.315's skew. HS.56 left as it is (the terrace's floor 66.43 holds).
- The fix (one rule, no per-room pin): model_ends() lays the flight on GroundWays.model_axis(), the outward normal of the
  upper room's side facing the lower room; the foot steps back along that axis only (MODEL_GRADE, MODEL_INSET as before).
  great_gates_smoke gains square_to_edge(): the planned way and the drawn model within a degree of that axis and the
  foot not aside, in the room view and in the window; the other gates checks unchanged.
- Validation on storage/tmp/batch-1028/trial (the user's accepted combined trial; client-only fix, so no new bake):
  before the fix the new check is red (10.66 deg, foot 1.33 aside) with the two old reds; after it great_gates_smoke is
  green (head x 5806.008 at the edge 5806.01, width 8.83; quick_gate PASSED, 67 Python modules). Map tier once on that
  trial (MUME_WORLD_FINE and MUME3D_HEIGHTS set, tests/run_all.sh --tier=map, logs storage/tmp/batch-1028/maptier-313):
  138 of 143. Reds: height_invariants (the 7 water rooms, FIX.312, as main); profiles_smoke (parked
  Man_Warrior_Female_Meshy, character data identical to main), rules_build_smoke (Bree's model 0.8 over its ground),
  found_fresh_smoke (found.json behind the layers: 561/129 against 560/127 stored, FIX.308's 118170 squeeze; the release's
  found step) all red the same on the shipped land with this client; entrances_smoke red on the shipped land too (Bree's
  float, doors under the land at hobbiton-hill 2434 and the Blue Mountains 86) and on the trial one more, fornost-erain
  3373 (its front's ground 1.88 over its base): FIX.308's sink-at-the-middle rule on the trial's land, the same class.

## Handoff / resume

Updated: 2026-10-29 CET
Commit: fix/batch-2026-10-28 (ef3b8314f the fix; merged with origin/main 566140aca)
Implemented: GroundWays.model_axis() and model_ends() on it (tools/found_gd/ground/ground_ways.gd); great_gates_smoke square_to_edge()
Validation: great_gates_smoke red before, green after on storage/tmp/batch-1028/trial; map tier 138/143 there, the five reds
main's (entrances_smoke one more instance, Fornost 3373, of the same FIX.308 class)
Next action: the integrator lands the batch with a release bake (found step included: found_fresh)
Blockers / unverified: no synthetic offset-pair rule test (the rule is checked on the Threshold's pair in the map); not
looked at on screen
Proposed TODO / changelog text: The marble stair to Moria's gate runs straight up to the terrace: a laid stair model runs
square to the upper room's edge, its foot stepped back only along that line.
