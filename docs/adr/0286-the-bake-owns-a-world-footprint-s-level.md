# 0286 — The bake owns a world footprint's level; it is read where rooms meet it, never a mean across a face
Status: accepted; its order ("solved before closed_sides") superseded by 0288
Date: 2026-12-07   Decided by: the Bake reshaping coordinator (option A of FIX.971, rules for the three open groups), the user away
Tags: bake, land, spaces   Tickets: FIX.971

## Context
A space standing in the world with no level of its rooms (a cave Portal's footprint, a house seen from outside) stood on the
mean of the land under its footprint's cells, worked out by the game (SpaceGround.unbaked()). Across a cliff its words state,
that mean laid flat ground over the cliff: the tunnel under Trail End stood at 128.96 beside 8657 and 123123, whose north sides
the words and the land hold as a rise of 7-8 units. The game joined their ground, so the cliff was never drawn.

## Decision
The bake gives every world space its level, heights.json `spaces` {space id: {"level"}}, which LayoutLand.space_level() reads,
the one reader; SpaceGround.unbaked() is deleted and a space with no level is a bake defect the bake's report lists and a test of
the baked world counts. bake/footprint_levels.py is the rule, solved before closed_sides measures the sides:
a miniature its FIX.366 level; a space by its front room that room's floor; a footprint, the first of: (1) the front room's
floor where it meets the footprint openly (a storey-0 room beside it whose side toward it is neither C nor L); (2) the open
rooms' median where they agree within a step; (3) the floor of the open room nearest the front room's floor, or with no front
floor the open room nearest the front Portal's spot; (4) with no room open toward it, the far end of the face across a beside
room's side as closed_sides measures it (closed_sides.face_ends(), the one profile): the front room's, else the faces' median
where they agree within a step, else the face of the room nearest the front Portal's spot; (5) with no room beside, the land at
the front Portal's spot. Each level's rule is in the bake's report (planes_faces.json `footprint_levels.by`), never in the
game's file; the open rooms rule 3 leaves more than a step off are listed with their side letters (`left_off`), the red to
report.

Whether a room and a footprint meet as one ground is the bake's too, decided where it knows both numbers: heights.json `spaces`
{id: {"level", "meets": [room ids]}} (bake/footprint_levels.py:meets()), the storey-0 rooms beside the footprint whose side toward
it is open after closed_sides and the exits rule (neither C nor L) and whose floor stands within a step of the level; never a
realised room of a miniature, and a miniature's footprint meets none. The game's GroundEdges.room_meets_foot() reads that list and
nothing else; it keeps no gap and reads no side letter of its own.

## Why
The footprint's ground is a decision about the land, and the bake owns the land: the game's mean crossed faces the words state.
The side letters stay what the words and the land say; a footprint takes its height from where it really meets the rooms.

## Consequences
A world space's ground moves where the mean crossed a face (83 of 295 footprints by rules 1-2 more than 0.5; the largest,
entrance-to-a-cave, 55.4 to 82.2). The client's room|footprint join reads the bake's `meets` list, with no gap or letter of its own:
an open room more than a step off its footprint keeps a seam until the footprint's level is laid into the land (follow-up ticket).
