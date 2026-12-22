---
id: "FIX.511"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FIX.511 — entrances_smoke red on main: three floating entrances, three seated doors under the land
## Goal and scope

tests/entrances_smoke.gd (map tier) was red on main a0d8bb75d: three seated cave mouths whose door stood under the land (120965 N,
2212 S, 110231 N) and three models reported floating (120597 S, 87 E, 115363 E). Owned: bake/mouth_land.py middle(),
bake/planes_faces.py (the plate move), bake/building_fronts.py, tests/model_float.gd, the floating check of entrances_smoke and
rules_build_smoke.

## Acceptance

- Every seated mouth's pocket is laid on its room's rectangle as the game draws it (MapLayout.rect_of()): no door under the land
  for a plate whose point the planes stage moved (entrances_smoke buried 0).
- entrances_smoke and rules_build_smoke read one floating rule (tests/model_float.gd); every floating model it does not exempt stays red.

## Validation

tools/preview_bake.sh --stale --then=entrances_smoke; tools/quick_gate.sh (plain); tools/handover_check.sh; tests/test_file_sizes.py.

## Decisions and evidence

- Cause of the buried three: the planes stage moves a plate's `c` to its core's middle, up to 5/16 cell off the room's rectangle where a
  portal's face clips one side; mouth_land.middle() (d96313929, 11-11) snapped `c` to a half cell, which over a quarter cell off took the
  wrong half cell: the pocket 8 units off the game's mouth (120965: c (209, -125.3125), rectangle middle (209, -125.0); side line z 2000
  baked, z 1992 drawn). 3 of 176 seated mouths are over a quarter cell off: exactly the three reds. building_fronts.cell_plate()
  (f93e2ff9d, 11-12) had patched the same fault for the fronts alone; deleted, one framing for both (the plate's recorded `middle`).
- The user, 2026-11-14 (through the coordinator): "Yes, share the rule": entrances_smoke uses the same float rule as rules_build_smoke, a
  shared tests/model_float.gd: the draped exemption (Placement.drape(): 120597 S's round ruined village over a dip at its square box's
  corner) and building_fronts_ratchet.json's named allowances only (87 E, Fable 2026-11-12), no new slack; every other floating entrance
  stays red.
- 115363 E (orc dark tower over the FEAT.227 gorge, bake row laid:false, 13.7 over the land): its own ticket FIX.513; not exempted.
- Verdict on the trial bake (1942d1989, 2026-11-15, captures in ~/mume/storage/fix513-2026-11-14/): right. The four moved fronts
  stand on their ground with their front on the named side and read as before: 1048 E (1048-play.png, the walled square seated
  by the road), 117459 W (117459-play.png, the timbered house), 117736 S (117736-play.png, the ruins facing the path), 1896 N
  (1896-play.png, the small house north of the road). entrances_smoke and rules_build_smoke pass on the bake.

## Handoff / resume

Updated: 2026-11-14 CET
Commit: see branch fix/entrances-red
Implemented: plates record `middle`; middle() reads it; cell_plate deleted; shared float rule.
Validation: see the hand-over report.
Next action: package with a bake from the planes stage.
Blockers / unverified: none (115363 E fixed by FIX.513 on this branch; trial bake green).

## Acceptance 2026-11-16: broken

The user's words (tools/accept.py, 2026-11-16-2236.json):

> The entrance is there, but it is higher then the mountains and its opposite side does not touch the mountain behind. It's like a portal almost standing in front of the mountain
