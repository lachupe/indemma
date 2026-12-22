---
id: "FIX.392"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-10"
---

# FIX.392 — Doorway frames take the enclosure's colour: green posts in a hedge, pale lintels from above
## Goal and scope

The bake's frame pieces (bake/side_pieces.py frame_pieces: posts, lintel) took the enclosure's colour, so a doorway in a hedge (room 112237, gap 3223,
gate 5490) had flat bright-green posts and a green lintel that reads pale from above. Rule (bake/side_frame.py): a green-dominant enclosure colour
(hedge, bramble, reed) gives timber posts and a dark beam lintel; any other colour (stone, timber) keeps its posts and the lintel is that colour
darkened by 0.6. Colours come from the bake: the look is checked after the landing's bake.

## Acceptance

- No frame post or lintel is green; the lintel is darker than the posts; stone enclosures keep stone posts (tests/test_side_frame.py).

## Validation

tests.test_side_frame, tests.test_side_pieces, side_draw_smoke. Look: after the bake.

## Decisions and evidence

Rule chosen from the code: only the green case changes posts; lintels are always darker.

## Handoff / resume

Updated: 2026-11-10 (the reopened leaf, branch fix/392-433-door-leaf)
Commit: see branch fix/392-433-door-leaf
Cause found: (1) open did nothing: 112237 has no MUME id in the map (2,600 rooms have none), so offline OfflineDoors never told
DoorState the room (it needed a numeric id) and every `open` answered "Ok." and turned no leaf; the room panel and dossier read the
same empty id. (2) The leaf of growth was laid for a fixed 2.6 gap whatever the bake laid, and the branches' and screen's halves
were hinged at +-1.3 even when built for a wider opening; opened, a thicket's halves bent 1.3 rad and still stood across about a
third of the way.
Implemented: DoorState.key_of()/local_of(): a room is known by MUME's id, else `map:<id>`; OfflineDoors, the room panel, the
dossier and DoorState's own lookups use them (one key, no second path). GrowthDoorway.build() takes the bake's opening (leaf_size,
else the entrance width) and every growth leaf (thicket, branches, secret screen) hangs between jambs leaf_width() apart (the
opening, never under 2.6); GROWTH_PART is now PI/2, so the halves fold square aside. No look decided in the client; the bake's
width only.
Validation: door_leaf_dispatch_smoke (new rule: a thicket or branches leaf covers a 1.4 and a 4.0 gap shut, its halves move out
of the middle open, a thicket leaves 0.5 clear each way, every leaf swings in Door.SWING_SECONDS); offline_doors_smoke (a room
with no MUME id: `open w` opens and turns its leaf, `close w` shuts it); doors, outdoor_doors, door_state smokes; quick_gate,
handover_check (see the report).
Next action: land; the user looks at 112237 east in game, shut and opened.
Blockers / unverified: the in-game look at a player's angle; the "part is free" could not be seen from above (the shut leaf
already spanned +-1.3 over a 1.4 gap), so the wider-opening rule is a rule for every growth leaf rather than a proven cause there.

Reopened 2026-11-09: the user, in-game: the green is ok, but the hedge leaf doesn't close the whole doorway (a part is free), and it doesn't react to open: open should slide the hedge aside or open the way.

Landed on main 2fe5e4e61 (checked 2026-11-09 by git log --grep; records pass). Needs the user's look or a verifier pass.

Updated: 2026-11-08
Commit: see branch feat/67-p22-s31
Implemented: bake/side_frame.py, frame_pieces uses it, test.
Validation: unit tests pass; side_draw_smoke see report.
Next action: land with the S3.1 package, check the look after the bake.
Blockers / unverified: look unverified until the bake.

Closed 2026-11-10 (follow-up session; the coordinator, from the Fable review of 2026-11-11, findings 11-12): landed on main (2555bce87, with FIX.433, in pkg-1110c). The user's in-game look is still welcome; a new report reopens it.
