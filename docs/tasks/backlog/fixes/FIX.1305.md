---
id: "FIX.1305"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "medium"
verification: {"visual": "15242, 15599, 7860, 8562 and 15870 show a rock shelf standing against the face, no floating or buried lane", "judgement": "The user accepts rock shelves out of the face, from pictures made before the bake"}
topic_plan: "self"
fast_check: "test_ground_ways, test_ground_ways_verified, test_ledge_points, test_ledge_courses, test_ledge_rule_owner, zigzag_ledge_smoke, ledge_points_smoke, ledge_rock_smoke"
deep_check: "verify_ground_ways on the bake: no notch lost, the ways without a course listed by key"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
landed: "c1e8b6ec21dc 2026-12-23"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1305 — Ledges drawn as ladders: 42 of 46 shipped ledge courses are 'notch lost' because the planes stage rewrites the land after the notch
## Goal and scope

Request: found by the FIX.371 worker, 2026-12-20, reading main's shipped world (d00fcdb9de, data/world/ways.json.gz and world.json).
world.json's ledges block says 47 planned, 47 shipped, 0 left to ladders; but ways.json.gz draws only 4 ground ways as `ledge`,
and 42 are `piece: ladder, chosen_by: "notch lost"` (3 of them over faces taller than 8 units): bake/ways/ground_between.py re-seats
each shipped course on the final land (ledge_course.seated()) and finds it no longer whole. This is FIX.533's bug (the planes stage
writes the land again after surface_bake.notch_ledges()), which was closed 2026-12-11 as a duplicate of FIX.365 and FIX.365 closed by
the bulk close without re-checking. It is still there.
Outcome as filed (revised 2026-12-21: see Acceptance): every ledge course the bake ships stands whole on the land the game loads, so it is drawn as a ledge, not as a ladder:
one owner of the course on the final land (plan after the last pass that writes the land, or keep the notch through those passes).
Depends on: none. FIX.371 (a face taller than ladder_most() is a ledge) adds about 77 more planned ledges; they only draw once this holds.
Constraints: ADR 0140 (one builder, the coordinator's bake); the facts row way.ground (owner bake/ways/seat_queue.py:seated) and
ledge.steep (bake/ways/ledge_course.py:ledge_whole).

Fact and owner: way.ground (bake/ways/seat_queue.py:seated); the notch: bake/surface/surface_blades.py:notch_ledges.

## Acceptance

Part a (ledges as rock shelves; the outcome is "against the face", no longer "on the notched land"):

- After a bake, ways.json.gz holds no ground way chosen by "notch lost" or "no shipped ledge".
- Every ledge drawn on a way between two rooms (107 of 108 today) is a walk from door to door: from each room's end of the way a leg follows the land to the first and the last tread
  (no steeper than ground that is no face, never through rock, air or the shelf's own rock), and the shelf between stands against its face at
  every tread and between treads: buried at most 0.45, hanging at most 0.35 (`ledge_course.holds`). The GDScript twin gives the same points
  (tests/fixtures/ledge_points.json).
- The one other ledge, the steep-path climb 8695|8749 (drawn in room 8748), is not walked in play: the figure goes straight up the path's line, not over
  legs and lanes, so the sweep's numbers leave it out (FIX.1411). Its course and legs pass the same check of verify, which reads the `pc` rows of layout.var too.
- The land itself stands over the route, between its points 0.5 apart, by up to 0.51 on top legs: 16429|16442 0.51, 111907|111925 0.43, 15574|15585 0.42; no
  other top leg over 0.32.
- A ledge's rock is closed where a lane turns or stops: a look along the lanes or from below meets a front first (`ledge_walk.hollow`, `check_hollow` of ledge_points_smoke).
- Every facet between a ledge's sections faces away from its rock (`ledge_walk.judged`, and `check_winding` of ledge_points_smoke on the drawn mesh).
- The whole walk is free of the rock a ledge draws, door to door: the rock ends beside the walker, over the head (2.0), or at most a step over the feet
  (`ledge_shelf.room`, twin `LedgeShelf`). A figure's body (1.7 tall, 0.37 to each side) swept along the route (`tests/ledge_walk.py`, on the shared fixture in
  both languages) has its middle line in no rock on the legs and the two steps, and there no rock over 0.45 above the feet. No rock comes out behind a crest by
  more than 0.35 past its own depth, and no lane jumps more than 3 out of the face between two treads.
- What stays, on the shipped land with the courses of world4: the body brushes rock on the shelf of 27 of 107 ledges, 45 units in all (358 on 99 before), at turns
  where short lanes close up over the head or the face juts; the middle line on 10, 11.7 units, most 3.5 at 6545|6546. The legs and steps: 2.1 units, at most 0.38
  over the feet (281 before). `python3 -m tests.ledge_walk data/world` gives the numbers again on a bake.
- Only a ledge carries a course and legs (`ground_between.as_piece`); verify refuses them on any other piece.
- A way with no such course is a staged ladder chosen by "no course". No count or list of keys is pinned: the land changes at the bake (6w's cuts).
  Today's count, on the world shipped 2026-12-21: 107 ledges, 22 ladders for want of a course; of the two steep-path climbs 8695|8749 is a ledge,
  8579|8580 a ladder.
- The user has accepted the look from pictures made before the bake.

Part b (after that acceptance): the notch, the 6w `ledge_course` pieces and ledges.json are retired; the stage-two switch keeps selecting the answered edges.

Moved to FIX.371: 8551 Below a Ledge to 8563 Dark Valley drawn as a ledge. Its ladder is chosen by the rooms' width (`ground_ends.wide_enough`), not by the notch.

## Validation

test_ground_ways, test_ledge_courses, test_ledge_rule_owner, test_long_climb_ramp, test_way_records_contract, test_ledge_points, test_ground_ways_verified, zigzag_ledge_smoke, ledge_points_smoke, ledge_rock_smoke.
On the bake: bake/verification/checks.py verify_ground_ways.

Capture rooms: 15242, 15599, 7860, 8562, 15870, 6545, 115210

## Decisions and evidence

- Census (FIX.371 worker, main d00fcdb9de): ladder/notch lost 42, ledge/profile 4, ledges.json 47 courses.
- FIX.533 history: MAPEDIT.796's notch once more on the final land was worse (lanes on a vertical cut line).

## Handoff / resume

Updated: 2026-12-20 CET
Commit: none
Implemented: nothing; filed.
Validation: none.
Next action: find which pass after notch_ledges() writes the land under the lanes (surface stage order, planes_faces), then choose the owner.
Blockers / unverified: whether the 4 surviving ledges are the ones away from tile seams.

## Handoff 2026-12-21 (part a)

Branch fix/1305-ledge-notch-1221 at 529aa7aefe, pushed, not gated, not handed over. Ran: the Python tests under Validation plus test_way_seat, test_way_pieces, test_way_trace, test_land_layout, test_bake_rules, test_count_bands, all passed. No Godot check, import, capture or bake has run on it. Waits for Godot: zigzag_ledge_smoke, ledge_rock_smoke, path_climbs_smoke, ways_ends_smoke, found_equivalence_smoke, bake_folder_smoke, the pictures, the landing gate. Pictures before a bake: storage topics/stabilize-1221/shots/FIX.1305.preview.py makes a folder of the shipped world with the new courses, read through MUME_WORLD_FINE; the views are FIX.1305.views beside it. MapLayout.plan_ledges cannot do it: only tools/found_gd reads it, the client draws baked records. Needs a bake: 3l, 6e, 6w, 7, 8, 8s. Left for part b: the notch, ledges.json, the ground_ways wording in data/count_bands.json (alone it would redo steps 5 and props).

## Handoff 2026-12-21 (part a, after the HOLD review)

Branch fix/1305-ledge-notch-1221 at 93243dee6d, pushed, not gated, not handed over. A course now carries two legs over the land and the shelf is judged between treads too; one fixture of points for Python and GDScript. The Python tests under Validation pass; no Godot, import, capture or bake has run. Needs a bake: 3l, 6e, 6w, 7, 8, 8f, 8g, 8s, 8t. Pictures before a bake: storage topics/stabilize-1221/shots/FIX.1305.world2 through MUME_WORLD_FINE, views FIX.1305.views; FIX.1305.world is the refused first version. Waits for Godot: zigzag_ledge_smoke, ledge_points_smoke, ledge_rock_smoke, path_climbs_smoke, ways_ends_smoke, found_equivalence_smoke, bake_folder_smoke, the pictures, the landing gate.

## Part b on hold, 2026-12-21

Bake process performance review (board e3c105f02fd3): step 7's second land pass, which part b would keep for the answered edges, changes 109 of 52,626,176 height points by at most 0.36 and costs about 340 s in every bake; 6 of 117 notches reach the shipped land, the same 6 without the pass. They are asking the user whether the whole pass goes, with a small step for the 493 edges whose answer differs. Part b waits for that answer; part a is not touched. Evidence: <storage>/bake-review-1221/steps/7.md.

## Handoff 2026-12-21 (part a, after the second review)

Branch fix/1305-ledge-notch-1221 at 98520f2527, pushed, not gated, not handed over. Lanes stand out at their turns and the drawn rock leaves a figure's height free (ledge_shelf.py, twin src/shared/map/ledge_shelf.gd); an arrow keeps no course. The covering Python tests pass; no Godot, import, capture or bake has run. Needs a bake: 3l, 6e, 6w, 7, 8, 8f, 8g, 8s, 8t. Pictures before a bake: storage topics/stabilize-1221/shots/FIX.1305.world3 through MUME_WORLD_FINE replaces world2, the seven views are FIX.1305.views. Waits for Godot as before: the import, zigzag_ledge_smoke, ledge_points_smoke, ledge_rock_smoke, path_climbs_smoke, ways_ends_smoke, found_equivalence_smoke, bake_folder_smoke, the pictures, the landing gate.

## Handoff 2026-12-22 (part a, the whole walk)

Branch fix/1305-ledge-notch-1221 at b5719df414, pushed, not gated, not handed over. The rock is cut clear of the whole walk and a body sweep measures it (tests/ledge_walk.py). Shipped land: 107 ledges, 22 ladders; none lost, 115256|115257, 16482|16488 and the climb 8695|8749 gained; 20 courses moved. verify_ground_ways does not look at steep-path climbs, and one is a ledge now. The covering Python tests pass; no Godot, import, capture or bake has run: the GDScript twin, the builder and the smoke are unrun. Needs a bake: 3l, 6e, 6w, 7, 8, 8f, 8g, 8s, 8t. Pictures before a bake: storage topics/stabilize-1221/shots/FIX.1305.world4 through MUME_WORLD_FINE replaces world3; the seven views are FIX.1305.views. Waits for Godot: the import, zigzag_ledge_smoke, ledge_points_smoke, ledge_rock_smoke, way_builder_smoke, path_climbs_smoke, ways_ends_smoke, found_equivalence_smoke, bake_folder_smoke, the pictures, the landing gate.

## Handoff 2026-12-22 (part a, climbs checked and facets wound)

Branch fix/1305-ledge-notch-1221 at e1e17e9ccd, pushed, not gated, not handed over. verify_ground_ways judges the six steep-path climbs by the same rule: none fails on data/world or world4 (data/world as a whole fails on six ledges baked before the legs, until the bake). A ledge's strips wind by the section's ring: 114,318 facets on world4's 108 ledges, 1,282 wrong before, 0 after, same triangles, 0 open edges. The covering Python tests pass; no Godot ran, so the builder and check_winding are unrun; pictures from b5719df414 lack the winding. The bake steps that wake are the same: 3l, 6e, 6w, 7, 8, 8f, 8g, 8s, 8t. Open, not changed because the shape was to stay: at every turn of the lanes both strips leave the shared section to the same side and nothing closes the rock's end there, so its hollow is open to a look along the lane (Python rays on 25 ledges: 44 turns, all 742 sampled points in the open part of the section meet a back face first, 681 no front of the ledge at all). It was so before; the edge count does not see it, since both strips share the section's edges. It needs one cap a turn in ledge(), no bake.

## Handoff 2026-12-22 (part a, the turns closed)

Branch fix/1305-ledge-notch-1221 at f8721ac8ce, pushed, not gated, not handed over; this answers the open point of the note before. ledge() closes the section at every turn and at both ends with facets that lie in the section itself, so the rock holds no more than before. World4, 108 ledges, 426 ends: of 271,000 looks along the lanes and from below 15,828 met a back first and 12,191 no front at all; now 0 and 0 (a front within 0.005 of a back counts as met). The walk measure is the same on every part. With the ends counted as walls of 0.001 one reading moves: 8490|8492, step on, 0.1 units of the body's side touch an end at 0.32 over the feet, the step height. Python only; the builder, check_winding and check_hollow have not run in Godot. Pictures must be taken from this commit; the preview stays world4 and no more bake steps wake.

## The user's answer 2026-12-22

Asked: do you like the look of the rock shelves, pictures ready in the morning? The user: "1 yes". Given before the before/after pictures existed (they are being taken from f8721ac8ce), so it settles the question whether ledges may be rock shelves out of the face; the pictures are still shown to the user before the bake, and anything that differs from what was described is named.

## Part b answered 2026-12-22

The user on step 7's second land pass: "And I guess I agree - get rid of it." (ADR 0523). Part b (the notch, step 6w's ledge_course pieces, ledges.json) moves to PERF.177 (second land pass) of the Bake session and goes in one branch with the pass, after part a has landed. This ticket ends with part a.

## Part b moves to PERF.177, 2026-12-22

The user on step 7's second land pass: "And I guess I agree - get rid of it." (ADR 0523, board 1f0209b257dc). The session Bake takes the notch, 6w's ledge_course pieces and ledges.json into PERF.177, after part a has landed. This ticket ends with part a.

## Handoff 2026-12-22 (part a, the smoke's guards)

Branch fix/1305-ledge-notch-1221 at 972869b8db, pushed, not gated, not handed over. Tests only; the ledges and the preview are as at f8721ac8ce. The first Godot run of ledge_points_smoke at f8721ac8ce had one red check of 158, a count of facets that fell short where corners of a narrow section coincide. check_winding now asks for a judged facet on every edge that has a length, in every strip, and check_hollow for a look at the middle of each section looked at to meet rock from every side; `ledge_walk.judged` and `ledge_walk.hollow` ask the same. A Python port of the smoke is green on the 8 fixture ledges and the 108 of world4. The changed smoke has not run in Godot.

## The user, 2026-12-22 (chat)

"Ledges are probably ok, skip more screenshots for now". So no picture is needed before its bake; the capture with the new rock colour (runs/1305-rock-shots.sh) was cancelled. Not seen by anybody yet: the new rock colour. The user had the sheet before-after.jpg named to him, whose 'after' side has the old olive rock. Not a closing word: ask again when it is in the game.

## Note 2026-12-25

Verify's ledge check knows a ledge between two waters (d50b4ff33a, in the night's bake); reviewed: LAND. Follow-up for the next bake branch, not blocking: water_ends() uses way_rules.waterside() with the surfaces the way_records check reads, so one rule holds the least rise of 1.2 and the room's floor; tests for a pair under 1.2 apart, a lifted upper end and the 0.01 tolerance.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
