---
id: "FIX.312"
kind: "fix"
status: "done"
priority: "P0"
area: "bake/water"
legacy_id: "FIX.312"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.312 — height_invariants: 7 water rooms off their floor (marsh rooms with a dry middle, lake rooms lifted by a dry point)

## Accepted 2026-10-29

The user: "merge labels, signs and fixes". All of it was already on main (round-2 signs ef466bd35, the floor labels 9b32c84cd, the batch with FIX.312/313/315); accepted without a further look, closed.

## Triage 2026-10-29

Priority P1 -> P0 2026-10-29: red on main; every release bake waits. (planner, mume3d-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

Type: task. Depends on: none. Blocks: green main, fix/bake1-one-folder (BAKE.1), the next release bake.

`tests/height_invariants_smoke.gd` (held check: every room the client stands on reads its drawn floor on the grid under
its middle) is red on 7 water rooms, the same rooms with the same amounts on main and on fix/reds-gates-invariants
(56 off before that branch). Green in the verifier runs of 2026-10-24 and 2026-10-26, red since run 26d.

Two causes, one rule class each:
- **Marsh rooms with a dry middle:** 1174, 12190, 11903, 101598. The marsh's dry share (`bake/marsh.py`, `dry()`,
  `share_field()`) lands on the room's middle, so the grid there is dry land above the water floor.
- **Lake rooms lifted by a dry point beside them:** 14674, 18161, 12036. A dry point next to the room raises the land
  under the room's stand.

Fix at the source (the reds worker's proposal, coordinator hand-over 2026-10-28): in `bake/marsh.py`, keep a
water room's stand disc (its middle, `planes_faces.STAND_DISC`'s share) out of the dry share, and keep the stand disc
at or under the water level, so that no dry point or dry share lifts it. **Do not loosen the check.**

## Acceptance

- A rule test on a synthetic marsh and a synthetic lake (a dry share or a dry point placed at or beside the middle):
  the middle reads the water floor. No map room pinned.
- height_invariants green on a trial bake with these 7 among the checked rooms; the check itself unchanged.

## Validation

The rule test (`tests/test_*.py` beside the marsh tests); a trial bake with `--verify`; the map tier once on that trial
bake (land-changing).

## Decisions and evidence

- Coordinator hand-over: `docs/tasks/thinkpad-queue/HANDOVER-2026-10-28.md` ("Branches not landed",
  fix/reds-gates-invariants @ 122492872, trial `storage/tmp/reds-e/trial`).
- Earlier water-floor fixes of the same kind: FIX.267 (12190 among its list), FIX.294 (14674 noted as held).

## Handoff / resume

Updated: 2026-10-29 CET
Branch: fix/fix312-water-rooms, based on fix/batch-2026-10-28 (the same function as its closed-side change)
Implemented: the cause was neither of the two above, it was one rule in `tools/water_bake.py` `closed_side_banks()`. It
banks only the rooms of a river or lake (WATER/RAPIDS/SHALLOW without marsh words), and its held middle disc (never cut,
never raised) covered only those rooms. A marsh room (1174, 12190, 11903, 101598) or a room under the water (UNDERWATER:
14674, 18161, 12036) is a room of water.json with a water plate, but not banked. So a river room's closed side beside it
took its water back up to CLOSED_CUT_OUT (4 points) past the side and stood CLOSED_LIP (0.2) over the level there, over
half of the room's middle. Now the held disc covers every room of water in water.json's rooms. marsh.py is unchanged.
Rule test: `tests/test_water_bake.py` ClosedSideBesideAnUnbankedRoomOfWater (a river beside a marsh room and a room under
the water: the sides are still banked, both middles read the water floor), red before the fix.
Validation: trial `storage/tmp/fix312/trial` (release.sh --run --no-push --no-found, every step and the verify ran, 913 s).
quick_gate on it (MUME_WORLD_FINE, MUME3D_HEIGHTS): height_invariants_smoke (floors off 0 of 20186), water_depth,
water_sheet, waterfront, waterfalls, waterfall_addons, water_flume, path_rivers, and the python modules: all passed.
Land moved against the batch trial (`storage/tmp/batch-1028/trial`): 81 points in 8 cells, the 7 rooms' and 12581
Outskirts of the Swamp's middles (cut-bed bank lowered 0.2 to 2.1, 101598's bank up to 0.54 where it now rises from the
held disc); 22 water points restored, none lost.
Next action: the coordinator merges it into the batch's release bake; the map tier on that bake.
Blockers / unverified: the full map tier was not run on this trial.
Proposed TODO / changelog text: FIX.312: closed-side banks hold every room of water's middle (marsh and underwater rooms too).
