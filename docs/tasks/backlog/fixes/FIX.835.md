---
id: "FIX.835"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.835 — A building front slid along its side leaves its room's door threshold unlevelled (118427 W, w7 release verify)
## Goal and scope

When a building front cannot seat at its doorway, bake/building_fronts.py `lay()` slides it along the side (slides_of(),
ADR 0163) and its model's door moves with it. The room's own door still stands at the doorway (world.json `doors`), and
nothing levels that threshold: the land there keeps what the terrace or its neighbours left it. bake/verify.py's door check
(doors.faults()) then finds the threshold off the room's floor.

Seen in package w7's release bake (2026-12-03, <storage>/release-keep/20261202-200402.Pc8C): the Dusty Old Cabin 118427 W
stood as a whole-cell portal (from FIX.797 slice 2's lost layout claims, since restored) and its front, 4.38 wide, slid
-3.0. Its door's threshold window held one dry point 1.71 under the floor beside the laid footprint. A smaller near size
(FIX.797 slice 2) makes a slide leave the doorway more often: a 9.6-wide front slid 3 still covered it.

Fact and owner: building.front_row / the seat (bake/building_fronts.py `lay()`, `seat()`); the doors' thresholds
(bake/doors.py). Decide which owns a slid front's doorway: the seat levels the threshold strip between the doorway and the
slid footprint, or a slide is refused where the footprint leaves the doorway's threshold.

## Acceptance

- Any front with `slid` leaves its room's door threshold at the room's floor (doors.faults() finds none for it), in a
  unit test on a synthetic window (a slope beside the doorway, the front slid off it).
- No per-room case: the rule holds for every slid front.

## Validation

tests/test_building_fronts.py (the new synthetic case); the next release bake's verify `doors`.

## Decisions and evidence

- w7 verify: "the portals' doors: every threshold at its room's floor: 2 of 509 off [('118427', 'west', -0.0, 1.71),
  ('13420', 'north', 1.61, 0.4)]". Both came from fix/near-size's lost layout claims (fixed in 3a1fd3821: `claim`), so
  this case does not arise on that layout; the slide gap itself stays.
- Threshold heights printed against the laid mask: the dip is a point of the window outside the front's laid land (not
  `keep`), next to the footprint.

## Handoff / resume

Updated: 2026-12-03 (FIX.797 session)
Commit: none
Implemented: nothing; filed from the w7 blocker.
Validation: none yet
Next action: whoever takes the building fronts next: write the synthetic case first.
Blockers / unverified: whether other slid fronts leave their doorway today is not measured (count rows with `slid` whose
|slid| > width/2 - 1 in data/world/mouth_seats.json).

## Closed 2026-12-17 (old bugs batch 16): gone

Measured on today's main (df13338e84) and its latest kept release run (storage tmp bake-kept 20261217-131323-world,
step 10's log): the verify's door check reads "the portals' doors: every threshold at its room's floor: 0 of 535 off []".
data/world/mouth_seats.json `buildings` holds 62 rows with `slid`, 47 of them with |slid| > width/2 - 1 (the measure
this record's blocker line asked for): every one of their doorways holds its threshold at its room's floor. The one
case seen (118427 W in w7) was, as this record's own evidence says, made by fix/near-size's lost layout claims (a
whole-cell portal), fixed in 3a1fd3821 (`claim`). The door thresholds have one owner, bake/edges/door_sites.py hold()
(planes join, before the mouths' land and the fronts), and the verify's door check (bake/verification/checks.py, rule `doors`) reads every one back each
release bake: a slid front that ever leaves its doorway's threshold off the floor fails that check, by rule, for every
room. No code change.
