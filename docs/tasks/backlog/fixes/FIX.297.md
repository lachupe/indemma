---
id: "FIX.297"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.297"
owner: "unassigned"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.297 — 7658 A Washed-out Trail: a way over the water the map calls SHALLOW is land, not a pond of its square
## Goal and scope

The user, 2026-10-25, at 7658 A Washed-out Trail (Misty Mountains), with a screenshot (the river's water sheet spread over the trail
room as a square-cornered dark patch with straight cell-line edges at the trail's own level, the player standing in it; the bank
beside a stepped, squared notch): "The trail is affected by some water but goes squarish. Why?" Its words: "The trail has been partly
washed away. It's still passable, but don't get too close to the edge. The trail goes east and south and the northwest edge has been
completely washed down into the river far below." Exits east and south (ROAD).

Owned: bake/fine.py (way_over_water(), natural_places()), tools/found_gd/rooms/place_floor.gd (way_over_water(), terrain_of()),
tests/test_held_over_drops.py, tests/place_floor_smoke.gd.

## Acceptance

- 7658 is no room of water in the bake (no reach, no water.bin points in its cell); its floor the land's (FIELD), on the main map and
  the trial land; the river (7714, 63.8) stays far below it (71.5).
- The client lays its floor as FIELD (PlaceFloor.terrain_of()).
- No other room flips (the marsh's wet paths and the sunken ones stay SHALLOW).

## Validation

tests/test_held_over_drops.py (the rule, the lists equal to the client's); tests/place_floor_smoke.gd. Needs a bake (water.json,
water.bin, surface.json) to change the drawn water.

## Decisions and evidence

Cause: MMapper gives 7658 the terrain SHALLOW, so the water stage (tools/water_bake.py water_rooms(): SHALLOW is a terrain of water)
took it as a room of water with no exit joining another room of water: a one-room lake body ("a room of water alone: a pond") at its
own floor, 71.5, its rect's union blurred and inset: the square dark patch over the trail, the player standing in it; the bank round
it (the water stage's levee) the squared notch. The river (7714, reach 2607 at 63.81) is a separate body 7.7 below. Same on main
(reach 2624) and on the trial land (reach 2522): the plate class 'water', water 71.5. Not a word read as wet ground, not an
open-water side: the map's terrain.

Rule (one list in the bake and the client): a SHALLOW room whose name names a way (trail, path, road, track), with a ROAD compass
exit, whose words put the water below it or the way washed out ("far below", "washed away/out/down", "into the river below") is the
land's: the terrain most of its ways lead to, else FIELD (natural_places(), PlaceFloor's plain table). On the shipped map it flips
7658 only: of the 21 SHALLOW rooms named a way, the marsh paths (11898-11907, 12090, 12254, 117838/9: wet, reeds, the Midgewater and
the Mitheithel's wetlands), A Sunken Trail 15714 ("Below the water surface ... hard and firm ground"), Dark Road 95028 ("submerged")
name no water below; the 9 SHALLOW rooms whose words say "far below" or "washed" name no way, but 7658.

The northwest edge's collapse scar (a raw earth bite falling to the river) is the land's face between 7658 and the river room 7714 the
planes stage lays; not a separate model.

## Handoff / resume

Updated: 2026-10-25 (CEST)
Commit: fix/washed-out-trail-7658
Implemented: the rule in bake/fine.py and tools/found_gd/rooms/place_floor.gd; tests.
Validation: unit tests and place_floor_smoke; no bake.
Next action: the next trial bake; then the user's eye at 7658.
Blockers / unverified: the drawn result needs the bake.
Proposed TODO / changelog text: FIX.297: 7658 A Washed-out Trail is a trail over the river, not a square pond of its own.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The trail itself is now dry land (no water sheet over the room), but the river beside 7658 still meets the room in a square-cornered, stepped notch with straight cell-line edges (overview, play-north): the 'squarish' look the user asked about. White untextured blocks also stand on the bank west of the player.

Look at: 7658 overview and play-north: the river's right-angled notch at the room's west/north-west corner

Pictures:
- <storage>/ticket-shots/2026-11-22-b1/FIX.297/7658-play-north.png
- <storage>/ticket-shots/2026-11-22-b1/FIX.297/7658-play-south.png
- <storage>/ticket-shots/2026-11-22-b1/FIX.297/7658-overview.png
- <storage>/ticket-shots/2026-11-22-b1/FIX.297/7658-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Rule landed (1a66d7370, FIX.292: 7658 is land, not a pond); verified 2026-11-22 failed: the trail is dry but the river still meets the room in a square stepped notch with white untextured blocks on the bank. Owner: water/rivers (bake shore). Table: docs/tasks/triage-stale-1130.md.

## Look 2026-12-25

Not decided by the pictures of the 10:15 bake: see storage/topics/bugfixing-1224b/look-findings.md for what is still to be looked at.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: stepped notch and white blocks at 7658, not rechecked. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
