---
id: "FIX.1032"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1032 — A way down linked to the way up under it stands outside its own room where the two rooms' rectangles differ (17493, 104840, 38943, 95897)
## Goal and scope

On today's world (2026-12-09) a way down that shares the column of the way up under it stands outside its own room, in the neighbour's, where the two rooms of one cell have different rectangles: 17493 down and up at [0, 20.2] (a half room, the south half of its cell, over 17502, a whole one; it was [0, 6.1]), 104840 down at [16.2, 4.1] (1x1 over 104839, 2x1; was [4.1, 4.1]), 38943 down at [10, 4] (over 38944, 1.5x1; was [4, 4]), 95897 down at [-4.07, 35.4] (0.75x0.25 over 95818, 1x1; was [-5.05, 2.85]). A room's own frame is 16 across, so a spot past 8 is past the room's line.

Red by it: tests.test_vertical_ways_census (piece_into_neighbour 6 against its ceiling 3: 17493, 38943, 95897, 104840 are the new ones; 21429 and 105221 are unchanged older rows), tests.test_way_supports (every way stands inside its room: 5 ends; a support stands within reach behind the way: 116245, 17493, 22650), and way_placement_smoke's "Every stacked pair's two ends stand at one point" (15 of 802; that check still compares the two rooms' own spots, the rule before a379302a74, and wants porting to one point of the plan as tests/test_way_columns.py has it).

Fact and owner: way.vertical (owner bake/steps/bake_ways.gd); the spot rule is WayRules.placed_own() / column_under() in bake/ways/way_rules.gd.

## Acceptance

- Every way up or down stands inside its own room (tests.test_way_supports) and no piece crosses into a neighbour beyond the older rows (tests.test_vertical_ways_census at or under its ceiling, which only falls).
- A way up between two stacked rooms stands under the room it leads to, so the way down over it shares its column inside its own room (tests/test_way_columns.py stays green).

## Validation

tests.test_way_supports, tests.test_vertical_ways_census, tests.test_way_columns on the next bake; a made-up pair (a half room over a whole one) through BakedFixture.ways() for the rule.

## Decisions and evidence

- Cause: a379302a74 (2026-12-09, MAPEDIT.1379 class) WayRules.column_under(), bake/ways/way_rules.gd:983-994, carries the lower room's way up through the two rooms' transforms into the upper room's frame. That is right only where the way up stands under the upper room. The way up is placed with both rooms' wall depths (way_rules.gd:168-173) and never with the upper room's rectangle, so under a smaller or shifted upper room its column misses that room and the carried spot lands outside it. Before a379302a74 the spot was copied as it was (inside the room, off the column).
- Evidence: today's data/world/ways.json.gz against the earlier world kept at <storage>/store-kept/20261209-221233-before-pull (the four rooms above; bake/tools/vertical_ways_census.py --json over today's world, <storage>/tmp/hunt/afterbake/census.json); rectangles from edges.json.gz frames.
- Proposed fix (bake side, class B): in placed_own(), for a way up to a stacked room, add to each side's depth the part of this room the upper room does not cover (the two rectangles in this room's own frame), so the way up is seated under the upper room by the same slots and walls rule; the shell rule (shell_placed) and the well branch need the same bound. column_under() then holds as it is. Not a clamp of the carried spot.
- The ceiling of tests/way_plate_ratchet.json does not rise.

- 2026-12-09 Diagnosis, second part (after-bake worker): two more Python tests are red on main from the same commit a379302a74. tests.test_way_arrive (3369 of 3374 ways say where the traveller arrives): the five without a spot are 104840 down, 118904 down, 17493 down and up, 95897 down, the ways standing outside their rooms. tests.test_way_columns (90 "lone"): 31 ways down name the column of a room below that has NO way up (a one-way drop: 17481 to 17482 "There is no way to get back up", 110064 to 17496, 110713 to 110704, 105888 to 105358; placed_own(far, ["up"]) places a way up that was only asked for, bake/ways/way_rules.gd:183, :264, :597), and 59 are the test's own fault: it looks rooms up in the frames of edges.json.gz only, and a room of the world frame is in `world` or at its whole map cell (tests/test_way_columns.py world()). Both are fixed on fix/after-bake-bake (needs the bake).

## Handoff / resume

Updated: 2026-12-09 Europe/Riga
Commit: none
Implemented: nothing (diagnosis only)
Validation: none on a bake
Next action: the ways lane builds the bound with a made-up rule test, then the next bake
Blockers / unverified: the proposed fix is not built or tried; 21429 and 105221 (stairs at the default corner crossing into 21430, 105229) are older rows, not looked at
