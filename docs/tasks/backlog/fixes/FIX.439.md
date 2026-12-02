---
id: "FIX.439"
kind: "fix"
status: "open"
priority: "P2"
area: "rooms/sides"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "verified by shots 2026-12-01: Room 11814 now has continuous block walls on north, east and west standing well above the figure's height, with the south wall broken only by the doorway; nothi"
verified_before: "2026-12-02"
---

# FIX.439 — 11814's ruined walls are low enough to look passable

## Goal and scope

The user, item 14: "11814: the ruined walls need to be higher; the north and east sections are block-built walls low enough to look passable."

## Acceptance

- A ruined wall on a closed side stands high enough not to read as passable (no lower than a man's height), the gaps of a ruin aside.
- As a rule where one exists, not a per-room patch.

## Validation

The side's listing row (tools/side_drawer_census) before and after; an off-screen picture before and after; the smoke of the rule touched.

## Decisions and evidence

From the user's in-game look, 2026-11-09 late (storage-notes/coordinator/USER-LOOK-2026-11-09.md); found without a ticket by the Fable review of 2026-11-11 (storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md, finding 4).
- 2026-11-11: scheduled as phase 1 of docs/current/plan-landscape-2026-11.md (bug fixes now, P2.2 block 2).

## Handoff / resume

Updated: 2026-11-11
Commit: branch fix/439-wall-heights (bake half)
Implemented: RUIN_TALL (1.8, 2.3), WALL_TALL (1.5, 1.8) one constant (bake/side_pieces.py); bake/side_stones.py: plan_sections (a ruin keeps one standing stretch of >= 40% of its length, a heap only beside wall), up to 3 courses (stack_walls), top course reaches the stretch height, upper-course damage only at a stretch's ends; hairline gap at a run's start/end fixed. Rule tests: tests/test_side_stones.py.
Validation: python tests, preview bake sides + capture 11814 (north and east walls stand chest to head height), side_one_drawer_smoke and side_drawer_ratchet_smoke ok on the preview, quick_gate PASSED. Sides with nothing above 1.7: 2011 -> 723 (of 2057 -> 2093 sides with block/wall pieces; own foot-relative measure).
Next action: land with the package; 11214 (coarse town wall) was fixed earlier in stand_ins.gd
Blockers / unverified: none

## Findings 2026-11-11 (worker, FIX.439)

Sides: 11814:north|11825:south and 11814:east|11826:west are kind closed, closure stone, no coarse body, no kit: the bake lays them as a ruined_wall course (mesh `block`, roles core/filler, plus stone and reed).
Their pieces (side_pieces.bin): north 98, east 101; one base stone 0.23-0.79 tall each; the courses stacked over them (stack_walls) end at the run's `tall`.
Cause in game terms: a ruin's standing stretch is rolled 0.7-1.05 units tall, its stubs 0.25-0.45, its heaps lower still; the whole run ends at a hip-to-chest height, so it reads as a wall to step over. 11214 was a separate cause (below).
- bake/side_pieces.py:105 `RUIN_TALL = (0.7, 1.05)` (and :104 `WALL_TALL = (1.1, 1.3)`, :106 `RUIN_STUB`), used by bake/side_stones.py `lay_stone_wall()` (line ~50 `tall = rng.uniform(...)`; line ~64 `cap = ... tall - sum(STONE_BASE_H)/2`). The cap is the whole stacked height over the base, so no standing stretch can exceed 1.05 (a drystone wall 1.3).
- Proposed rule for New Worker (bake/side_* is theirs, not edited here): on a closed side the standing stretches of a ruin_wall/drystone_wall are rolled no lower than 1.8 (a man's height; RUIN_TALL to about (1.8, 2.4), with stack_walls() allowed up to 3 courses where cap >= 1.2), stubs and heaps stay as the ruin's gaps (the T0 filler keeps the line closed, the gaps stay under 0.9). A rule test: every closed side's longest standing run of block pieces has a top >= 1.8 above its foot, apart from stub/heap stretches.
- Count (data/world/side_pieces.bin on main): 2056 sides carry block or wall pieces; on 1441 no piece is taller than 1.7, on 933 none taller than 1.0. By the constants no ruined_wall or drystone_wall side can reach 1.8 (caps 1.05 and 1.3). Examples: 12832:north| (73 pieces, tallest 1.4), 12834:south| (81, 0.89), 98198:east| (73, 0.64); 98198:south| (80, 0.63).

11214:west|11417:east (coarse town_wall:stone): 9 `wall` pieces, each 2.08 wide and 3.27 tall (town_wall SPEC 2.0 x 3.2). Cause (fixed here, outside New Worker's files): src/runtime/rooms/stand_ins.gd `_wall()` shortened each course toward the top (end = 5 - j*0.5..0.9), so the shape was a stepped pile, scaled to 3.27 tall it stood as separate narrowing columns with sky between them. Now each course spans the whole run, staggered joints, no holes. Rule test: tests/stand_ins_smoke.gd (the top course of a wall runs at least 85% of its length).
Pictures (main's bake, this branch's runtime): storage/verify-shots-1111/fix439/n.png and e.png (11814 north and east: knee-to-hip ruin, passable looking), w.png (11214 west after the fix: one closed wall); before: storage/verify-shots-1111/fix437b/side.png.
Next action: New Worker applies the height rule above in side_pieces.py/side_stones.py.
