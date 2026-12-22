---
id: "FIX.449"
kind: "fix"
status: "done"
priority: "P2"
area: "render/land"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.449 — Lower storeys of a city: the world's land drawn dark and saw-toothed over them
## Goal and scope

The user, 2026-11-11 (picture, Ost-in-Edhil; "also happens in Tharbad"): standing in 13351 "Toppled Stacks"
(space ost-in-edhil, storey -1, the citadel shaft of MAPEDIT.537/B2), a huge dark land surface with saw-tooth
triangle edges covers half the view over the city's lower storey. On a storey of a city space below the land, the
world's land over the city must not be drawn across the view: either it is hidden, or cut cleanly along the
footprint. Fixed at the source for every city space with storeys below the land, not per room.

## Acceptance

- Standing on a storey below the land in any city space, no land triangle is drawn dark or clipped across the view
  over the city's footprint; no saw-tooth edges.
- A test guards the rule on a made-up city with a storey below the land, not today's map.
- Storeys at or above the land look as before.

## Validation

Off-screen captures (tools/world_capture.gd, room view) in 13351 and one Tharbad storey < 0 room, before and
after, in ~/mume/storage/verify-shots-1111/dark-land/; the guarding smoke or unittest; tools/quick_gate.sh;
tools/handover_check.sh. A bake only if the fix is in the bake: one tools/preview_bake.sh run.

## Decisions and evidence

Reported via the coordinator (mume-53), 2026-11-11.

Closes with New Worker's instance-land ticket (storage-notes/p22/instance-land-plan-2026-11-11.md): that plan gives
every instance of two or more storeys its own baked land and deletes the client's single-storey surround, the cause
here. No client patch (coordinator, 2026-11-11).

Cause (diagnosed 2026-11-11): the client's instance surround (src/runtime/world/instance_surround.gd,
surround_field.gd, surround_mesh.gd), not the world's land (every capture says "land hidden"). The surround is made
for ONE storey, MapWindow.surround_storey() -> floor_storey() -> Storeys.town_base(): Ost-in-Edhil's storeys -1..3
all key to -2 (storey -1's FIELD rooms with ROAD exits stand "over town" -2, FIX.71/FIX.436); Tharbad's 0..3 key to
-1. Its holes are only that storey's rooms (gather_some(): SpaceNesting.members_at(space, storey)). Round the base
storey's rooms under rock (Ost -2: 15 underground CITY, Tharbad -1: 2 underground WATER) SurroundField.sample()
raises rock to ROCK_EDGE 4.45 a FACE out, then +ROCK_RISE up to ROCK_RISE_MOST 14 (plus the skirt's SKIRT_RISE up to
60), darkened by DARK_FROM/DARK_LEFT near rooms with an unseen ceiling. Grid.LEVEL_HEIGHT is 4.6, so that rock
stands over the storeys drawn on top of the base (-1 and 0 in Ost, 0 in Tharbad), which are not cut out: a dark,
faceted slab over the body's own room, its saw-tooth edge the rock/ground blend line on the coarse tiles.

Evidence: ~/mume/storage/verify-shots-1111/dark-land/before/ostorb.png and ostorbfar.png (orbit over 13351: dark
rock covers the room; only an L of wall pokes through) against hide-surround/ostorbfar.png (--hide=surround: the
room and the city stand clear; hide-distant and hide-spaces change nothing); ost0orb.png (storey 0: dark rock
patches through the street ground), thar0orb.png and tharbridge.png (Tharbad storey 0: a dark jagged slab at the
lower left over the street wall). First-person views in 13351 (ost0..270.png) show little: the rock is outside the
walls. A tried client cap (surround never over the next storey's floor when storeys are drawn over it,
Storeys.drawn_over()) is kept as a diff for reference only: dark-land/fix449-headroom-wip.diff (its smoke addition
did not yet load its made-up town); not to land.

Check for the instance-land ticket: the same captures (world_capture.gd --view=ostorbfar:13351:orbit:30:0.7:70,
--view=thar0orb:11521:orbit:30:0.7:70) show no surface over the rooms of the storey walked.

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin)
Commit: on branch fix/city-lower-storey-land
Implemented: record and diagnosis only; no code change
Validation: captures listed above
Next action: none here; closes with New Worker's instance-land ticket
Blockers / unverified: the user's exact picture was not seen; the orbit captures match its description

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: status blocked; diagnosis only, closes with the instance-land ticket; city land rewrites since (FIX.998, PERF.91)
