---
id: "FIX.527"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.527 — Way Station of Tower Hills 113722: leaving south lands in an open field; the station is a loose hut and broken tower pieces (113719)
## Goal and scope

The user, 2026-11-15, with a picture of Wagon Trail by a Way Station 113719 (the Tower Hills): "This is where i land when leaving
room 113722 to the south. File a ticket and notify coordinator, this is for the entrances ticket. Totally broken". Picture:
`keep/finds/user-pictures/2026-11-15-wagon-trail-113719-way-station.webp` (in keep/, beside the repo). For the entrances work:
FIX.515 (way-in models stand mid-room; fix/entrance-placement) and its class.

113719's words: "Bending from the south to the east, a trail follows the flow of the hills ... An old way station butts up against
the steep hillside to the northwest." Exits: [north], east, south, [west]. Panel: "Drawn: tower entrance north"; "Missing: old way
station · wild reclaiming the land". 113722 is Way Station of Tower Hills, the inside, and the user left it by its south exit.

What the picture shows:
- The player stands in an open field in the middle of 113719, with nothing at their back. Leaving the station south should put
  them at its door, with the station behind them.
- The way station is not a building against the hillside to the northwest. What stands there is a row of tall, broken
  dark-stone tower pieces along the slope (the "tower entrance north"), a rock face with a green arch in it, and, apart from both,
  a small wooden hut standing free in the field north of the player.
- So the instance's way in is drawn as a tower (the wrong kind: a way station, not a tower). It stands on the slope north instead
  of northwest against the hillside, and the hut stands loose in the room. 113722's south exit and 113719's [north] do not meet
  at one door.

Class, for the entrances ticket: a building instance entered from an outdoor room must have one way in. It stands where the words
put it (here: northwest, against the steep hillside), in the kind the words name (way station: a house or hall, not a tower). It
sits on the side shared with its front room, and the inside room's exit opens at that door. Compare the proposed ticket "instance
icons placed off their front side" (arch -> lead, 01:20), which is the same rule.

## Acceptance

- Leaving 113722 south puts the player at the station's door in 113719, with the building behind them.
- The way station is drawn once, as a building against the northwest hillside, where the trail passes. There is no loose hut and
  no tower pieces in its place.
- The rule over all building instances (one way in, on its front side, the kind the words name) holds, with a count before/after
  as part of FIX.515's class.

## Validation

As FIX.515's class tests and census; after landing, tools/verify_tickets.py capture of 113719 and 113722.

## Decisions and evidence

Filed from the user's picture only; not diagnosed.

## Handoff / resume

Updated: 2026-11-15
Commit: none
Implemented: nothing
Validation: none
Next action: the entrances worker (FIX.515) takes it as a sample of the class
Blockers / unverified: none

Capture rooms: 113722, 113719

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 113719 still shows a loose small hut in the open field and no way station against the northwest hillside; 113722 is a free-standing box

Look at: 113719 from the south after leaving 113722

Pictures:
- <storage>/ticket-shots/2026-11-27-1602/FIX.527/113722-play-south.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.527/113722-side-south.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.527/113722-overview.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.527/113722-close.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.527/113719-play-south.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.527/113719-side-south.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.527/113719-overview.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.527/113719-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Only 860b5e4b0 (filed 2026-11-15); verified 2026-11-27 failed: 113719 still a loose hut in the open field, no way station on the hillside, 113722 a free-standing box. Class of FIX.515/FIX.528 (building way-ins). Same place as MAPEDIT.229. Owner: other: entrances/building instances (FIX.515 class). Table: docs/tasks/triage-stale-1130.md.

## Closed (2026-12-17)

Old-bugs batch 7. Verdict: solved another way, by the house-front rule decided after the 2026-11-27 failed check.
- ADR 0163 (the user, 2026-11-28: "Outside, may overlap neighbour", "One house, both doors"): every building front stands
  outside its doorway with its front on the side line, one model per house (bake/planes/building_fronts.py lay(), lay_all());
  bake/planes/house_faults.py counts `core`, `no_model` and `double` at the land stage and the release verify.
- The way station now (data/world/mouth_seats.json, edges.json.gz): 113719:north|113722:south is one `house` front
  (space:way-station-of-tower-hills, model mapedits_b_stables_wooden_hamlet, the hand's 12.8 x 11.06 footprint, slid 1.5 along
  the north line); the west way to the stable 113720 draws no second building; no tower piece. The player arrives at the side
  he came through (src/runtime/app/walker.gd arrival_side(), spot_in_room(came_from)), at that door.
- The L-shaped house over the north-west corner is the user's own map edit MAPEDIT.229 (open).
- Capture rooms for the verifier: 113722, 113719.
