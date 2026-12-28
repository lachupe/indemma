---
id: "FEAT.729"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "18058 up and 36309 up show dwarven steps, cheeks and newels inside the way; 37590 up is judged by House kit", "scenario": "A figure walks the stair as before, and a stair whose look the room's words ask for stays"}
topic_plan: "self"
fast_check: "kit_stair_smoke"
deep_check: "stairs_smoke and way_kit_smoke, then the pictures of 18058, 36309, 37590 and a two-storey climb"
track: "House kit track"
---

# FEAT.729 — Dwarven halls draw the dwarven stair
## Goal and scope

Request: House kit's order of 2026-12-22 (board 7e60e9732fbb): "FEAT.729, the dwarven stair with the parts that exist (rail and winding form only as a written proposal)".
Correction by House kit, 2026-12-22 12:03Z (board e088e4aa9f95): "One change before the review: the 24 ends that would lose a rock-cut, sandstone, mossy or weathered look keep today's stair
wherever that look comes from the room's own words; only looks no word asks for may go. List them. The clear width of 1.16 m and the whole steps in ruined halls are fine. The winding form: yes
in principle, but after the user has seen the straight stair in a picture; name one room in Moria and one in the Blue Mountains for it."
No words of the user on this ticket are recorded here.
Outcome: a straight stone stair in a finished dwarven room is laid from the dwarven step, cheek and newel instead of sixteen boxes. Excluded: rail and winding form
([proposal](../../../plan/dwarven-stair-rail-and-winding-proposal.md)), rough and natural rooms, mines, wood, iron, slopes, ways over the ground, and a model a hand names.
Depends on: none.
Constraints: only the drawing changes; spot, footprint, climb, opening and the line the figures walk stay the way's record (ADR 0330 material, ADR 0506 kind and support). Rough rooms and
mines keep theirs (ADR 0087). No list of rooms. No bake.

Fact and owner: `way.kit_stair`, `src/runtime/rooms/kit_stair.gd:draws`; beside it `way.pick`, `src/runtime/rooms/room_ways_builder.gd:pick_model`.

## Acceptance

- In a finished room whose wall kit has stair parts, a straight stone stair shows dwarven steps, and going up also cheeks and newels. See 18058 up (Blue Mountains) and 36309 up (Moria).
- An installed stair whose look the room's own words ask for stays; one no word asks for gives way. A hand's choice stays.
- The stair stays inside the way's footprint and reaches its height, and figures walk it as before.
- The user has seen a picture of the straight stair. The winding form is decided only after that.

## Validation

House kit reports the Python tests green on the merged branch. No smoke has been run, no picture taken, no frame time measured.
Smokes to run: `kit_stair_smoke`, `stairs_smoke`, `way_kit_smoke`, `ways_ends_smoke`, `way_mouth_smoke`, `ways_on_ground_smoke`, `open_air_climb_smoke`, `arrow_way_smoke`,
`barrier_preload_smoke`, `architecture_smoke`.
Capture rooms: 18058, 36309, 37590
Pictures to take: 18058 up, 36309 up, 37590 up, and one climb of two storeys.
Not covered by a test: that `RoomWaysBuilder.build()` hangs the parts in a room and that a hand's choice wins there (by reading only).

## Decisions and evidence

- Rule: `KitStair.draws()` asks for a finished room, stone, a straight stair, a wall kit named in `data/house_kit/dwarven_stairs.json` and a climb its footprint can hold.
  The installed model is chosen first and stays when one of its tags stands at the start of a word of the room (`RoomWaysBuilder.asked_for()`).
- Counts, replayed on the bake of 21 December: 98 ends in 82 rooms change (90 boxes, 5 sandstone, 3 rock-cut), 69 ends in 54 rooms of them in Moria. 16 of the 24 ends with an installed
  model keep it. 38235's two ends stay boxes, too steep for parts. Up to 8 more ends come under the rule after FIX.1505's bake.
- House kit, 12:03Z: the clear width of 1.16 m and whole steps in ruined halls are fine.
- Review by a fresh reviewer, 2026-12-22, at f9903a8f5b: LAND, no blocking finding (review-feat729-stairs.md).

Open:
- 37590 up, 37477 down, 37443 up and down and 38016 down: the words speak of worn or broken steps, but boxes stood there, so no look was kept and they get a clean stair. House kit decides with
  the picture of 37590.
- 37190 down gets the dwarven stair although "these ancient stairs" would fit the mossy flight: `pick_model()` finds "rough" inside "through", puts the rock-cut flight in the same pool and
  picks that one, which no word asks for. Its stair up stays mossy. Matching at word starts in `pick_model()` would change 33 of 555 stone stair ends on the map; not decided.
- The winding form waits until the user has seen a picture of the straight stair.

## Handoff / resume

Updated: 2026-12-22 13:35 CET
Commit: f9903a8f5b (first commit 95046e07b0), branch `feat/dwarven-stair-729-1222`; merged into `feat/house-everywhere-1222` as 800382f315 (tip now 6b4f9acfe2). Not on main.
Implemented: the straight stair from step, cheek and newel, and the rule for looks the words ask for.
Validation: review LAND at f9903a8f5b; Python tests green, reported by House kit; smokes, pictures and frame time are missing.
Next action: run the smokes and take the four pictures; House kit decides on 37590, then the user sees the straight stair.
Blockers / unverified: every smoke, every picture, frame time. The ticket stays open until the pictures are seen.

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked (status unchanged: the code, 800382f315, is on main; verification missing). Text saying not on main is out of date. Stage 1a: look at 18058 up, 36309 up, 37590 up and one two-storey climb. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).

## Note 2026-12-28

Pictures of the straight stair on the nb5 world, rooms 18058 36309 37590 37461 (storage/topics/house-kit-1228/pictures-stairs-729.jpg): stands and passes the ceiling cleanly in all four. Open: 37590 says 'Huge, broken stone steps climb the south wall', the stair drawn there is whole and carved; it needs a broken variant. 37590 lies in Moria, so it belongs to the Moria round.
