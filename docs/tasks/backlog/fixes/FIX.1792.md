---
id: "FIX.1792"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "way_models_walk_smoke: porch lamps hang over their door leaves; after the bake 105226, 8020 and 8344 walk in at their window"}
topic_plan: "self"
fast_check: "way_models_walk_smoke porch lamp line"
deep_check: "a map-wide rule test that the window and the door leaf are at one spot, after the bake"
implementers: ["02145e90-a40a-4b1b-9bf0-f117c511578b", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
review: {"reviewer": "fresh Opus subagent", "model": "opus", "day": "2026-12-26", "sha": "9d54eeb03f", "verdict": "land", "check": ["way_models_walk_smoke"], "remaining": "the bake's window at the door leaf (85 of 167 leafed fronts differ): leaf offset per model in data/model_doors.json, the window keeps its one writer, the seat stands the model so the leaf lands on it; 105226, 8020, 8344 green after the bake; do not close", "source": "independent review 2026-12-26, run fix-1757-1792-fronts-1226-1226-103752-1429816", "topic": {}, "recorded_by": "02145e90-a40a-4b1b-9bf0-f117c511578b"}
track: "House kit track"
---

# FIX.1792 — The bake puts a house front's window at the middle of the model's box, the game walks to its door leaf; and the porch lamp hangs at the box's middle
## Goal and scope

Request: review of FIX.1777, 2026-12-26 (storage/topics/bugfixing-1224b/review-independent-1776.md): the bake puts a house front's window at the middle of the model's box while the game walks to its door leaf; the porch lamp hangs at the box's middle. The user, 2026-12-26, to every bugfixing session: "fix bugs AT ROOT CAUSE, not with a quick patch over the symptom. Find why it happens, fix that for every place it affects."
Outcome: a front model's window, door leaf, walk and porch lamp are at one spot.
Depends on: fix/bugfixing-joint-1225k (the lamp half stands on f66f798a0d).

Fact and owner: way.side (bake/edges/way_sides.py:row) and house.front (bake/edges/houses.py:record_of).

## Acceptance

- The bake's window of a house front stands at the model's door leaf, where the game walks to, not at the middle of the model's box; the count of fronts over 0.3 apart (85 before) is given.
- The porch lamp hangs at the drawn door, not at the box's middle.
- The walls line of way_models_walk_smoke prints and counts its second excuse (side-stood, no leaf, drawn at the middle).
- The porch lamp of a house drawn as a front model hangs over its door leaf, on every such house (way_models_walk_smoke, porch lamp line: 0 beside).
- The window the bake writes and the door leaf are at one spot for every front model with a leaf (85 are more than 0.3 apart today); 105226, 8020 and 8344 are green in way_models_walk_smoke after the bake.
- One writer of way.side's window; no hand placement of the user moves.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

Named checks: way_models_walk_smoke.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>
way_models_walk_smoke: the porch lamp line proves the lamp half (red on f66f798a0d plus the test alone: 15 of 53 beside the leaf). The window half needs its own map-wide rule test and a bake.

## Handoff / resume

Updated: 2026-12-26
Commit: claude/fix-1757-1792-fronts-0f35dd (dcac519ecb and later), pushed as fix/1757-1792-fronts-1226
Implemented: lamp half only. One decider of where a front model's door is drawn (PortalIcon.front_door, src/runtime/rooms/portal_icon.gd), read by the walk, the census tools and the porch lamp; the walls line prints its second excuse. This branch does not close the ticket.
Validation: independent review LAND as partial (2026-12-26). Gate not passed: way_models_walk_smoke red on 105226, 8344, 8020 and tools/test_step_folders.py fails on the rented host (bwrap).
Next action: the window half, two steps, not started and waiting for the lead's answer. Step 1: tools/model_doors.py records each face's leaf middle across the face in data/model_doors.json (Python and numpy on the .glb, no Godot). Step 2: the window keeps its one writer (way_sides, edge stage, unchanged) and the seat (bake/planes/building_fronts.py, stage 6e) stands the model so that its leaf is on the window: along = window - leaf middle x drawn scale. keep_opening then needs no change. Moving the window instead is ruled out: the seat's scale and place are decided at stage 6e from the land, after the edge stage wrote the window, so a moved window would need a second writer.
Blockers / unverified: how many seats cannot take the shift (side too short, plot flank) is not counted; moved models change the land under them and need a bake from 6e.

## Decisions and evidence

2026-12-26, from the review of FIX.1777 (storage/topics/bugfixing-1224b/review-independent-1776.md): bake/planes/building_fronts.py uses the box middle, BuildingFront.door_of the measured leaf (85 fronts differ by more than 0.3). No side piece stands at any of the 85 leaves today. Moving the bake's window needs keep_opening changed too: it refuses 105226 and 8020, whose model's middle is at 14 m on a side of half 8 m. attach_inhabited_porch hangs the lamp at the box middle. way_models_walk_smoke's walls line has a second, uncounted excuse (side-stood, no leaf, drawn at the middle): print it.

## Independent review 2026-12-26 · 9d54eeb03f · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: opus
- day: 2026-12-26
- sha: 9d54eeb03f
- verdict: land
- check: way_models_walk_smoke
- remaining: the bake's window at the door leaf (85 of 167 leafed fronts differ): leaf offset per model in data/model_doors.json, the window keeps its one writer, the seat stands the model so the leaf lands on it; 105226, 8020, 8344 green after the bake; do not close
- source: independent review 2026-12-26, run fix-1757-1792-fronts-1226-1226-103752-1429816
- recorded_by: 02145e90-a40a-4b1b-9bf0-f117c511578b

## Window half: state, numbers and plan

State 2026-12-26: the window half is not built and is not to be built yet. The next bake carries FIX.1748, FIX.1749 and FIX.1757, which change these fronts (105226, 8020 and 8344, the three red rooms, among them). So: bake, recount with the probe, then the user's yes (108 houses moving is a visible change to the towns) and an agreement with House kit. **Numbers, from the released bake as the game loads it.** 579 front ways read, 167 with a door leaf; in 108 the leaf is more than 0.3 from the baked window (the review's 85 was against the model box's middle). Shift median 1.21, max 10.41 (105226 north); 89 shift 4 or less (median 1.03). No village or town moves. No shift newly overlaps a road-terrain room; painted paths and trails, water and land slope are not checked. 11322 south (-0.69) is cured by the same rule; 105226, 8020, 8344 shift -10.41, 7.09, -1.53 and end closer inside their plot. **The 7 that cannot shift freely.** Newly onto another room's walkable square: 117032 west (-5.36), 105522 north (7.37). Further past their own plot: 117664 east (4.65), 1920 south (2.11), 5996 west (1.15), 103154 east (0.61), 108546 west (0.31). The builder's proposal, not decided: leave them where they stand and have the rule test name them; the other way is to shift each as far as it is free. **Hand placements.** 14 of the 108 have a hand-stated position along the side, 3 of them not zero: moving those 3 needs the user's yes. **Case with no leaf.** 8640 north (cave front, 2.00 off): the leaf rule does not reach it; it needs its own rule. 14094 has no leaf either and is FIX.1757's. **Where the data is.** Rows: <storage>/bugfix-1226/1792-front-shift-rows.txt (one SHIFT| JSON line a front; shift, cores, plot_over, row). Measuring tool: branch probe/1792-front-shift-1226 @ ba6b218547, tests/zz_probe_front_shift_smoke.gd, never to land; rerun with rented.sh tests probe/1792-front-shift-1226 zz_probe_front_shift_smoke after merging the new bake's main into it. **Plan A (agreed with the lead for when it is built).** tools/model_doors.py records each face's leaf middle across the face in data/model_doors.json (numpy on the .glb, no Godot). The window keeps its one writer (bake/edges/way_sides.py); the seat (bake/planes/building_fronts.py, 6e) stands the model so the leaf is on the window: along = window - leaf middle x drawn scale. keep_opening unchanged. The same branch brings tools/found_gd/layout/layout_placement.gd in line with FIX.1757's centring. **Plan B (to weigh then): move the window to the leaf, not the house to the window.** No house moves. The obstacle: the seat's scale and place are decided at 6e from the land, after way_sides wrote window.at, so way_sides cannot know the leaf's spot. One writer can be kept only by moving ownership: for a way into a front model way_sides writes no window.at and the seat stage is its sole writer (its row in docs/contracts/facts.json), or the seat's scale is decided at the edge stage before the window. A later step that overwrites way_sides' value would be a second writer: ruled out. keep_opening must then allow the window anywhere the seat stands the door (it refuses 105226 and 8020 today), and the side's wall pieces must follow the moved window.

## Note 2026-12-26

26 Dec: this ticket's finished part is merged in fix/bugfixing-laptop-1226d @ 14946d5e74810aee0706fcd5e777e9e8ba2e6358, handed to Bake maintenance for the next bake. The ticket stays open for the rest. Its first working branches were deleted after the merge.

## Decision 2026-12-30 (the user)

30 Dec, the user's decision. Asked: 1 (recommended) slide the houses until the door and the entrance meet, in a later bake; seven without space and three placed by hand stay put; 2 leave them. The user, 2026-12-30: 'b I don't quite get it, why slide hauses and not doors? But if that works, ok'. So 1, if it works. Before building: count again on the bake of 30 Dec (the numbers are of 26 Dec), agree with House kit, pictures of a few streets before and after.
