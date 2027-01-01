---
id: "PERF.300"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "Performance tickets"
verification: {"scenario": "728 builds in steps under 15 ms"}
topic_plan: "self"
fast_check: "the room build timing of FIX.2147"
deep_check: "the same timing over all rooms with props and no floor record"
stage: "handed-over"
branch: "perf/245-sound-steps-0101@a998394102a8b03d226b2ee75700f4a5cf9527ea"
worktree: "mume3d-far-inputs"
stage_note: "Part 3: ground reads kept per corner, quiet village houses laid ahead, drafts let go when the window or a settlement leaves the tree. Gate PASSED, review LAND. Left: houses renewed by a find, first loads, a play check with a window."
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-far-inputs", "branch": "perf/245-sound-steps-0101@a998394102a8b03d226b2ee75700f4a5cf9527ea", "started": "2027-01-01T16:27:26Z"}
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
review: {"reviewer": "fresh reviewer, 1 January evening", "model": "Claude Opus", "day": "2027-01-01", "sha": "2aaf4f500740", "verdict": "land", "check": ["test_step_schedule.py", "test_gate_lists.py", "room_steps_smoke"], "measured": "8f took 642 s on 1 worker in bake0101b; after the change not measured", "remaining": "8f's time in the next full bake", "source": "<storage>/topics/gate-44-0101/REVIEW.md", "topic": {}, "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
---

# PERF.300 — Room 728 takes about 70 ms to build in one go and has no baked floor row
## Goal and scope

Request: found while measuring FIX.2147, 2026-12-28.
Outcome: building room 728 blocks no frame for more than about 15 ms (the user's limit).

## Acceptance

- 728 builds in steps under 15 ms each on the rented machine's measure, or uses its baked floor.
- Rooms with props and trees but no floor record in their baked row are counted.

## Validation

The room build timing used for FIX.2147, before and after.

## Decisions and evidence

- 2026-12-28 (2147-findings.md): 728 rebuilds in 68-71 ms, 480 in 16-25 ms, 774 in 11-15 ms. 728's baked row has trees and props but no ground;
  the ground phase is only about 10 of the 70 ms, the rest is not measured.

## Handoff / resume

Next action: split the 70 ms by phase.
Blockers / unverified: none

## Note 2026-12-31

In play room 728 is never built in one go: the ladder makes it in pieces (ground, four sides, tail, ways, six furniture stages); the 68 to 71 ms were the synchronous rebuild (rebuild_rooms), which finds no longer use after PERF.317. Its own pieces in a warm game are not measured: on the probe's first visit the start's loading is in them, and its second visit came from the cache. Over 8,334 rooms at 49 places (probe/room-pieces-1231 @ 39c1b08bf5, headless, storage/topics/discovery-rebuild-1231/pieces-1.log) the pieces over 15 ms are: furniture (room.props) 349, tail 103, ground 67, make 17, all other stages 13; and 71 of 528 spaces. The furniture is PERF.102's.

## Independent review 2027-01-01 · 9c2313492707 · fresh reviewer, 1 January

- reviewer: fresh reviewer, 1 January
- model: Claude Opus
- day: 2027-01-01
- sha: 9c2313492707
- verdict: hold
- check: wall_stuff_smoke, trunk_middles_smoke, way_drafts_smoke, portal_draft_smoke, room_ladder_smoke
- measured: pieces over 15 ms on the same 49 places: ways 162 to 27, make 87 to 10, ground 85 to 48
- remaining: F1 and F2 before landing, F3 to F7 on the same branch; room 728 still has pieces of 176 to 209 ms
- source: <storage>/topics/room-pieces-0101/REVIEW.md
- holders: fresh reviewer, 1 January
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## First part 2027-01-01

Branch perf/300-room-pieces-0101: kit table asked once per mesh, trunk heights in one pass, ways shaped on a worker, kit house fronts laid ahead. Review findings F1 to F7 repaired at a67c78de94. Left, slow pieces of the second run: first mesh of a model (ground about 41, ways 20, spaces 22; a way's own leaves are not in BarrierPreload), Legend houses 9, town houses in the tail 6, RoomCeiling.outline_of in 776 (408 ms, once), knob_on_land 6, ways 118701 and 120162, house materials' first load. Room 728 still has pieces of 176 to 209 ms, most of it keep_clear_of_spaces (164 ms) and first reads of models. 11,908 rooms have trees and props and no floor record; most are taken to be rooms whose ground the land draws, not broken down; 29 rooms of the 158 with a long piece are among them. A headless probe must set RoomLadder.ways_threaded = true. Study, review and logs: <storage>/topics/room-pieces-0101/.

## Independent review 2027-01-01 · 9036ab4d6c6d · fresh reviewer, 1 January

- reviewer: fresh reviewer, 1 January
- model: Claude Opus
- day: 2027-01-01
- sha: 9036ab4d6c6d
- verdict: land
- check: wall_stuff_smoke, trunk_middles_smoke, way_drafts_smoke, portal_draft_smoke, room_ladder_smoke
- measured: pieces over 15 ms on the same 49 places: ways 162 to 27, make 87 to 10, ground 85 to 48
- remaining: second part on perf/300-houses-ahead-0101: ceiling outline of 776, first loads, town and Legend houses, N1 of the second look; a play check with a window
- source: <storage>/topics/room-pieces-0101/REVIEW.md
- held_by: fresh reviewer, 1 January
- answers: The same reviewer's second look: F1 to F7 repaired, seven mirror lines hold
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Independent review 2027-01-01 · 08c99919c6 · second fresh reviewer, 1 January

- reviewer: second fresh reviewer, 1 January
- model: Claude Opus
- day: 2027-01-01
- sha: 08c99919c6
- verdict: hold
- check: room_ladder_smoke, portal_draft_smoke, barrier_preload_smoke, kit_load_smoke, lane_bend_smoke
- measured: room 776 408 to 0.3 ms; town houses 18-52 to 4-15 ms; Legend houses 32-198 to 3-18 ms, outliers 27 and 35
- remaining: G1 and G2 before the gate, G3 and G4 on the same branch; G6: tails of 18854, 2746, 9548, 102574 still over 15 ms
- source: <storage>/topics/room-pieces-0101/REVIEW-2.md
- holders: second fresh reviewer, 1 January
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Independent review 2027-01-01 · 771c82f416b6 · second fresh reviewer, 1 January

- reviewer: second fresh reviewer, 1 January
- model: Claude Opus
- day: 2027-01-01
- sha: 771c82f416b6
- verdict: land
- check: room_ladder_smoke, kit_warmer_smoke, portal_draft_smoke, barrier_preload_smoke, kit_load_smoke, lane_bend_smoke
- measured: room 776 408 to 0.3 ms; town houses 18-52 to 4-15 ms; Legend houses 32-198 to 3-18 ms, outliers 27 and 35 (headless)
- remaining: tails of 18854, 2746, 9548, 102574; outside houses 30 to 59 ms; houses renewed by a find; R1 quit order of drafts; room_with_way_out one piece per turn; a play check with a window
- source: <storage>/topics/room-pieces-0101/REVIEW-2.md
- held_by: second fresh reviewer, 1 January
- answers: The same reviewer's second look: G1 to G4 repaired, G7 needs no change
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Independent review 2027-01-01 · 40f39dec55 · third fresh reviewer, 1 January

- reviewer: third fresh reviewer, 1 January
- model: Claude Opus
- day: 2027-01-01
- sha: 40f39dec55
- verdict: land
- check: drawn_height_smoke, portal_draft_smoke, room_ladder_smoke
- measured: last piece, headless: 18854 15.5-26.7 to 4.2-5.5 ms, 9548 17.6-18.6 to 2.7-5.5, 102574 16.1-23.8 to 3.1-6.0, 3909 16.4-23.2 to 5.5-10.7, 2746 14.5-22.1 to 7.5-7.7 once 16.2; quiet houses 20-33 to 1.2-3.8
- remaining: H1 drape job at an unplanned quit, H2 test's own readbacks; houses renewed by a find 18-38 ms in place; first loads; a play check with a window
- source: <storage>/topics/room-pieces-0101/REVIEW-3.md
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Note 2027-01-01

Two of bake0101b's preflight reds came from this ticket and stood on main since 14:44 on 2027-01-01: test_frame_scopes (the lay's scope opened in lay_on, not in _process) and test_broken_steps (looked for the stair drawing in room_ways_builder.gd, moved to room_way_plan.gd). Repaired on fix/main-python-reds-0101 @ 18526b3b8fd13855d8bc2935ae1839d40c704d36, gate PASSED 227 s, review LAND (storage/topics/room-pieces-0101/REVIEW-REDS.md); the branch also repairs two reds of FEAT.764. The landing gate never ran them: its list holds at most 40 Python tests.

## Independent review 2027-01-01 · a5a67b9cac · Reviewer a277b66a (third part)

- reviewer: Reviewer a277b66a (third part)
- model: Claude Opus
- day: 2027-01-01
- sha: a5a67b9cac
- verdict: land
- check: settled_drape_smoke, portal_draft_smoke
- measured: last piece of a room, ms, before and after: 18854 15.5-26.7 to 4.2-5.5; quiet village houses 20-33 to 1.2-3.8
- remaining: houses renewed by a find, first loads, room 2746's once 16 ms, a play check with a window
- source: storage/topics/room-pieces-0101/REVIEW-3.md, Look at H1 and H2
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Independent review 2027-01-01 · a998394102a8 · Reviewer a277b66a (third part)

- reviewer: Reviewer a277b66a (third part)
- model: Claude Opus
- day: 2027-01-01
- sha: a998394102a8
- verdict: land
- check: settled_drape_smoke, portal_draft_smoke, room_ladder_smoke
- measured: last piece of a room, ms, before and after: 18854 15.5-26.7 to 4.2-5.5; quiet village houses 20-33 to 1.2-3.8
- remaining: houses renewed by a find, first loads, room 2746's once 16 ms, a play check with a window
- source: storage/topics/room-pieces-0101/REVIEW-3.md, Look at a998394102
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Decision 2027-01-01: the landing gate's list may hold 44 Python tests

The user, 2027-01-01, asked whether the limit may go from 40 to 44 for four checks that were red on main unseen: "Raise to 44". To build on main after bake0101b: tests/test_gate_lists.py 40 to 44; tests/land_tests.txt gains test_frame_scopes, test_no_game_mouth_land, test_procedural_standins and test_broken_steps, scope gd. Scope gd only, because with gd,data an edit of layout_hand.json would pick 27 modules and that separate limit of 25 was not asked about.

## Note 2027-01-01

The list of 44 (the user, 2027-01-01: "Raise to 44") is built on perf/300-gate-list-44-0101 @ dd17b3409c: test_frame_scopes, test_no_game_mouth_land, test_procedural_standins and test_broken_steps, scope gd, about 6 s together; room_steps_smoke waits for the distance walked instead of 8 frames (not yet run). Review LAND at 2aaf4f5007. Known gap: test_broken_steps and test_procedural_standins also judge data, but wake on gd only, because data would break the limit of 25 tests for a landing of layout_hand.json. Waits for bake0101b: then main merged in, one landing gate, hand-over.

## Note 2027-01-01

Handed over 21:18 on perf/300-gate-list-44-0101 @ 9308e19b0f; its landing gate is red only in old_kit_smoke and test_old_kit_list (room 101801, red on main, MAPEDIT.1857).

## Independent review 2027-01-01 · 2aaf4f500740 · fresh reviewer, 1 January evening

- reviewer: fresh reviewer, 1 January evening
- model: Claude Opus
- day: 2027-01-01
- sha: 2aaf4f500740
- verdict: land
- check: test_step_schedule.py, test_gate_lists.py, room_steps_smoke
- measured: 8f took 642 s on 1 worker in bake0101b; after the change not measured
- remaining: 8f's time in the next full bake
- source: <storage>/topics/gate-44-0101/REVIEW.md
- recorded_by: d166a7ab-cd58-5fc9-98a4-64cf6941fdbb

## Note 2027-01-01

Houses renewed by a find (18 to 38 ms in place) are left as they are. By the code FoundLand.redraw asks it only for the door of a hidden way in the moment that way is found or forgotten, and StandInRenew once for a house whose model arrives after the house was drawn, which the warmer's reading ahead mostly prevents. So it is a single hitch, never in ordinary walking; laying it in pieces would need a second path through LocalSpaces.renew_root for that. How often it happens in real play is not measured. What keeps the ticket open: first loads, 2746's once 16 ms, and a play check with a window.
