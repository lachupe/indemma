---
id: "FIX.513"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-17"
---

# FIX.513 — 115363 E: the orc dark tower front stands at the floor over the FEAT.227 gorge (bake row laid:false), 13.7 over the land
## Goal and scope

The hand front of Rough Cavern (space:rough-cavern), an orc dark tower at 115363 east (hand_front width 10, depth 10), floats 13.7 over
the land: entrances_smoke and rules_build_smoke fail it. Since the canyons landing (FEAT.227, land/c2b, release bake 1432b7b07,
2026-11-13 09:41) a gorge bed at about -5 runs north-south through the room under the tower (floor 8.43). The bake's front row
(mouth_seats.json buildings "115363:east") says laid false: "would make a cliff of its own (4.2 up, 11.2 down); and the floor under it
is not levelled: the strip leaves the window"; before that bake it was laid. The game stands it at the floor anyway, no foot (a stood
front gets none, Fable 2026-11-12), so it hangs over the gorge.

## Acceptance

- The tower stands on land the bake holds (or the gorge yields to it), or the hand front moves: no portal model over 0.6 above its ground.

## Validation

entrances_smoke and rules_build_smoke after a bake.

## Decisions and evidence

- Found in FIX.511 (2026-11-14). The gorge is not under the tower's place: the tower is. The hand stands it past the bridge's east end
  (portal at 516.8125, the side line at 516.5), on the east bank, where a rock spire stands 11 to 12 over the floor. Its cut into the
  spire read as "a cliff of its own" (11.2 over the footprint; an outcrop's cap is 9.3), so no seat beyond the line held and the
  fall-back stood it inside its room: on the bridge's deck, over the gorge (13.7 of air). The canyons bake only moved the spire's rim
  past the cap (before it: laid at 5.5 x 5.78, cut 9.38).
- The words: the bridge has "a door at its east end" over a "moat-like canyon"; the site's reading of the way: a gate set into a
  cliff, "a huge steel gate in the spire's western wall, reached by a railless stone bridge over a canyon"; the user (MAPEDIT.73 I):
  "115363 east of there must be a castle icon with high tower".
- Decided by Fable, 2026-11-14: the gorge keeps its place and the tower keeps the hand's; the land yields behind it, not under it. A
  building front whose site's reading sets it into a cliff (sites.json entrance `set_into` "cliff") is cut into that rock: the land
  behind and beside its footprint may stand a rock face's height over it (mouth_land.rim_most("rock_face"), 13.3), since that face is
  the cliff its words name and no cliff of the terrace's own. Its pad over the land beside it stays an outcrop's, so no front is raised
  on a spike or a pad at a gorge's rim (87 E stays inside). building_fronts.rim_of(); the row says `set_into`; --verify reads the same
  cap. Not chosen: bending or narrowing the gorge (it is where the user put the canyon floor, MAPEDIT.73 H, and it was not under the
  footprint); seating the tower at the gorge's floor (the door is at the bridge's end).
- The class: 4 fronts are set into a cliff (195 W, 4780 W, 111503 E, 115363 E); on the trial land only 115363 E changes (the others
  stand inside for another's land beyond their line). The check for the class is the shared float rule (tests/model_float.gd, FIX.511):
  any front left over a gorge stays red in entrances_smoke and rules_build_smoke.
- Left: a dark tower's inside fall-back can never level its strip (10 deep + 4 = 14 units, the window reaches 13: "the strip leaves
  the window"); no front needs it today.
- Verdict on the trial bake (1942d1989, 2026-11-15, captures in ~/mume/storage/fix513-2026-11-14/ and fix513-2026-11-15/):
  right. 115363-playE.png and 115363-wide.png: the dark tower stands on the east bank at the bridge's east end, its door at the
  deck's level, its foot on the spire's rock: not floating over the gorge, not buried. 115363-play.png (orbit yaw 0, size 46) is
  black in both runs while playE, wide, frontE and eyes0 are clear: the capture camera stands inside the canyon land (the game
  cuts the land along the line of sight; the capture does not), not a fault of the tower.

## Handoff / resume

Updated: 2026-11-14 CET
Commit: see branch fix/entrances-red
Implemented: building_fronts.rim_of(), set_into_of(), CLIFF_SET; verify's mouth_rims() reads the front's own cap; unit test.
Validation: unit tests pass; trial bake of 1942d1989: entrances_smoke and rules_build_smoke pass; captures right (see Verdict).
Next action: land with FIX.511 (bake from the planes stage).
Blockers / unverified: none.
