---
id: "FIX.701"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.701 — Chests in 707 (A Hunting Cabin) and 21923 (On a Flet) not seen in off-screen pictures: drawn at run time, need an in-game check route
## Goal and scope

The chests of 707 and 21923 (FEAT.397's chest models) do not show in off-screen pictures. They are run-time props: RoomProps
(tools/found_gd/rooms/room_props.gd) reads the room's words including the contents lines, MapProps.build()
(src/runtime/rooms/map_props.gd ~35) places them, rule `chest` in data/props/rules.json (~1088) picks the model from the
line's words; both lines are fixture/chest in data/items/room_objects.json. A picture alone cannot judge them, so this ticket
asks for an in-game check.

- **707 A Hunting Cabin** (Lhun Valley, INDOORS). Words: "A large stone chest is here." The room is inside the building
  model Small_Cabin.glb (`models_inside`); its inside shows only while the body stands in the room (map_roof.gd ~1186
  `take_off`, inside_only.gd), so an outside capture shows only the cabin.
  Route: to 709 On a Dock (next to 708 A Small Pond and 272 The Nan Duin), `open door east`, `east`
  into 707. Or from 706 A Backyard Garden: `search`, `open door south`, `south`.
  Look for: a STONE chest (not wooden) against a wall inside the cabin.
- **21923 On a Flet** (Lorien, FOREST, a tree room: found.json `bake.aloft`). Words: "A large encrusted cedar chest is
  standing here"; the description has "an old chest and a low bench". Props stand on the flet deck; the canopy may hide them
  from an overhead camera (not verified).
  Route: from 21913 On a Windy Hill `west` to 21920 Golden Wood, `climb up` to 21923; or `north` from 21924 On a Rope Bridge.
  Look for: a cedar chest and a bench on the platform, not covered by leaves.

## Acceptance

- In the game (the user's live check, told before and after), both chests stand in their rooms with the model their words
  ask for; or the cause of a missing one is named (inside-only view, canopy, Discovery mode, a doubled plain box).
- If an off-screen view can show them (a capture standing inside 707; a below-canopy eyes view in 21923), record that view
  for verify_tickets so later checks need no live walk.

## Validation

Live walk on the routes above, or an eyes capture standing in each room on a current main.

## Decisions and evidence

Laptop, 2026-11-29 (L-JOB tickets-1129 from mume-19), from code and data reads; Godot not run. Not verified: whether
Discovery mode hides props of rooms not yet found; whether the live contents line for a container (fixed_objects.gd: a
container "is drawn as itself") adds a second plain box (object_view.gd ~88) next to the map prop. Related: FEAT.397.

## Handoff / resume

Updated: 2026-11-29 CET
Commit: none (ticket only)
Implemented: nothing
Validation: none yet
Next action: eyes capture standing in 707 and 21923, then the live walk if still unseen
Blockers / unverified: see above

## Decision 2026-12-11: closed

The user, 2026-12-11 (trackc-decide-1211): close, together with FIX.701 / FIX.20 (one question for the pair). The look it waited for is taken in playtest; anything wrong there becomes a new ticket with its own pictures.
