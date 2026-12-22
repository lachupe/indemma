---
id: "FIX.858"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.858 — A front's opening slope stays out of a plateless room's core while that core still follows the planes
## Goal and scope

The doors package's front opening (fix/doors-front-opening, bake/planes_faces.py opening_sides() and door_openings(): a building's
front stands on a pad at its way's floor, past its side line and in its room's own strip) lets the planes' land solve carry the pad's
slope into the core of a neighbouring room that has no plate. The planes hold a room's core only through its plate (`owner` in
bake/planes_region.py), so the 25 rooms with a heights.json core and no plate have free core points. Wanted: an opening's slope never
moves another room's core (notch-core's rule: a room's core is never loose), while those cores still follow the planes as they do
without any opening.

Fact and owner: room.floor's ground (heights.json `core`); the planes' land solve (bake/planes_region.py held_points_step()) and the
opening (bake/planes_faces.py door_openings()).

## Acceptance

- Against a bake of the same inputs without the opening, no room's core points move over 0.25 except under its own front's seat.
- The 25 plateless rooms' cores still take the planes' land (not held at the land the bake started from).
- The ground census (bake/ground_census.py floor_seams) does not rise.

## Validation

A planes replay with and without the opening on one bake's snapshot (as below), the cores compared; tools/quick_gate.sh.

## Decisions and evidence

Measured on the doors package's failed bake (landing gate attempt 8), replaying its planes stage with and without the opening
(scratch copies of the keep stores; the replays' land compared point by point):

- Cores moved by the opening: 8547 up to 5.9 lower over 14 points (no plate; the slope from 8557 E's house pad at its floor 49),
  8557 2.5 (its own front's seat, now outside its doorway, cut 3.8), 110840 1.1.
- Not the cause: the seat (bake/building_fronts.py keeps every heights.json core in its `keep`), nor the opening over the core itself
  (the opening kept off every core changed nothing there).
- Tried and refused: holding a plateless room's core at the land the bake started from. 21 of the 25 moved 1 to 30 against the
  bake without the opening (8547 12.8): the planes reshape those cores in the plain bake too.
- The seam census did not rise: 6 seams with and without the opening, the same rooms (110305, 99911, 22456, 96414, 12587, 11820).
- The 25 plateless rooms with a core: 6584, 6587, 7136, 8547, 8676, 14534, 15252, 15272, 15273, 17483, 38006, 38007, 38008, 109116,
  109117, 109138, 109193, 112028, 112391, 119692, and 5 more of the same kind (list them with heights.json `core` and surface.json
  `plates`).

- A dock room's floor (fix/doors-front-opening @ 6c8d94b70, the release verify's 8557 E): heights.json keeps a dock room's planes floor,
  11 docks, 5 over 1 from their deck (8557 48.97 against its deck's 47.91, 13452, 96418, 105294, 119474); the game stands the room at
  its deck (water.json `decks`, GroundHeight.baked_floor()), and the doors' hold and the release check read bake/doors.py game_floors().
  One floor in heights.json too would take the second copy away.

For a look with it (not chased in the doors package):

- Fronts still moved for want of a spot, another room's land past the line: 1151 E, 18265 W, 972 W.
- Fronts the opening seats with more earthwork (fill plus cut): 4668 S +3.2, 112849 N +2.7 (now outside its doorway, fill at FILL_MOST).

## Handoff / resume

Updated: 2026-12-03 (Europe/Paris)
Commit: none (ticket only)
Implemented: nothing
Validation: none
Next action: after the doors package lands, design how an opening's slope stops at a plateless room's core (a held edge or a fade
off the core) and prove it by the replay above.
Blockers / unverified: the 5 plateless rooms past the 20 listed.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 2a962a1e96 and f025652e9e (12-03) on main: opening slope stays out of plateless core; replay not re-run
