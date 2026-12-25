---
id: "FIX.957"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "f14cde95f6 2026-12-18"
requests: []
dropped_requests: ["FIX.951"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.957 — Open sides of model-building rooms whose kit pieces stand on another floor (storeys, cellars, towers)
## Goal and scope

Found while building FIX.951 slice B (2026-12-06): `tools/side_closers_census.py` on main's baked files counts 31 open sides of
rooms under a building model. Nearly all are `own_off_line`: the room's own kit pieces exist but stand at another floor than
the room is drawn at (storeys, cellars 6169 and 9175, towers 17767-17769 and 14410); also 18761 S held as `stretch` and 18548 E
partly closed. Not the held-"model"-unseen class FIX.951 removed. Find the one owner of the floor a model room's kit pieces
stand at and make it agree with the room's drawn floor.

Fact and owner: find with `tools/facts.py who` (side pieces' floor vs the room's drawn floor); a new row if none.

## Acceptance

- Every side of a room under a building model is closed at the room's own floor, by a rule the side bake proves (T0-style).

## Validation

Rule test, quick_gate, a coordinator bake, side_closers_census shows no own_off_line on model rooms; views 6169:eyes:0,
9175:eyes:0, 17768:eyes:0, 14410:eyes:0.

Named checks: tests/test_side_closers_census.py asserts that no side of a room under a building model is open with its own kit pieces off the room's floor (own_off_line count 0).

## Decisions and evidence

Census notes: <storage>/tmp/951/worker-b.md.

## Re-check 2026-12-17 (old bugs batch 22): still real, cause found

On origin/main c2edf61d5d, data/world/heights.json gives these rooms storey 0 with a `stand` a whole storey (STOREY 4.6) away from their `level`. Examples: 17767 level 8.37, stand 12.97; 17768 stand 17.57; 17769 stand 22.17; 6169 level 4.30, stand -0.30. There are 27 such rooms, among them 110719, 2201, 113010, 116574, 118067, 118070, 118101, 14411, 17190, 17831, 17903, 18823, 21922, 22494, 22498, 22647, 98051, 98309, 98691, 5993, 17770 and 17771 (762 is a tree-top, laid as canopy).

`spaces.off_land()` and `side_frames.off_storey()` ask only `storey`, so the land pass lays these rooms. Its ground, `support.of_folder()`, is height_fine, which holds the level and never the stand. So `side_kits.ground_sides()` and `seat()` put the kit pieces at the level, for example z 8.37 for 17767, while the room is drawn at its stand. 9175 and 14410 have no row today. 110723 (no stand), 13982 (floor 1 under level) and 118093 (0.77 over) are other classes.

Proposed fix (not made: it needs a coordinator bake, and it crosses the open owner of room.floor, bake/land/story.py):
- `off_land()` also names a storey-0 row whose stand lies at least STOREY/2 from its level.
- `off_storey()` gives those rooms storey 0.
- `world_storeys()` then lays them on their own floor ground, as it lays rooms off storey 0, with no change to the client's tile storey.
- Check first that the side plan (world_bake's `off_land(side_rows)`, made before the stands exist) splits the same ways. Otherwise the plan keys a way by its pair while the pieces split it. Feeding it found.json bake.levels through `drawn_floors()` may be enough.

Views: 6169:eyes:0, 17768:eyes:0, 14411:eyes:0.

## Handoff / resume

Updated: 2026-12-17
Commit: none
Implemented: nothing (cause and plan above)
Validation: none
Next action: find the owner of the pieces' floor
Blockers / unverified: none
Updated: 2026-12-18 CET
Commit: branch fix/957-storey-off-land-1217 (Refs: FIX.957)
Implemented: the world's part. spaces.off_land() is the one answer to "is this room off the land?" (fact room.off_land): a story
storey, or a drawn floor half a storey or more off its floor (a land room aside). The 27 storey-0 rooms of heights.json drawn a storey
over or under their land (6169, 14411, 17767-17770 among them) are no longer laid by the land pass on height_fine;
side_frames.world_storeys() lays their kit on their own floor (spaces.off_storeys()). The side plan reads the same rule from the
found lifts (dry run: plan and final name the same 120 rooms). The storey-only side_frames.off_storey() is gone.
Validation: rule tests in tests/test_side_frames.py; dry run over heights.json; quick_gate. No bake.
Next action: coordinator bake, side_closers_census (own_off_line on 6169, 14411, 17767-17769), views 6169:eyes:0, 17768:eyes:0,
14411:eyes:0. Then the frame rooms: 9175 and 14410 are not world rooms (no heights.json row), nor 18761 S and 18548 E; their
own_off_line has another cause, not touched here.
2026-12-18 (bake1218all preflight T7 8 "no record" on 5992, 5993, 6142, 6155): the plan and the pieces each computed the split's `off`,
the kept plan by the old rule. The side plan now records its `off` in sides.json (schema 2) and side_pieces splits by it; the preflight
names an older plan a layout change.
Blockers / unverified: the bake and the census; the frame rooms above.

## Capture

Capture rooms: 6169, 9175, 17768, 14410
Look from the south from inside the room.
Next action: off_land()/off_storey() name storey-0 rooms whose stand is a storey off their level; check that the side plan agrees; coordinator bake; side_closers_census
Blockers / unverified: needs a bake; the plan-stage rows lack stands
Updated: 2026-12-17 CET
Commit: branch fix/957-storey-off-land-1217 (Refs: FIX.957)
Implemented: the world's part. spaces.off_land() is the one answer to "is this room off the land?" (fact room.off_land): a story
storey, or a drawn floor half a storey or more off its floor (a land room aside). The 27 storey-0 rooms of heights.json drawn a storey
over or under their land (6169, 14411, 17767-17770 among them) are no longer laid by the land pass on height_fine;
side_frames.world_storeys() lays their kit on their own floor (spaces.off_storeys()). The side plan reads the same rule from the
found lifts (dry run: plan and final name the same 120 rooms). The storey-only side_frames.off_storey() is gone.
Validation: rule tests in tests/test_side_frames.py; dry run over heights.json; quick_gate. No bake.
Next action: coordinator bake, side_closers_census (own_off_line on 6169, 14411, 17767-17769), views 6169:eyes:0, 17768:eyes:0,
14411:eyes:0. Then the frame rooms: 9175 and 14410 are not world rooms (no heights.json row), nor 18761 S and 18548 E; their
own_off_line has another cause, not touched here.
Blockers / unverified: the bake and the census; the frame rooms above.

## Reconciled 2026-12-18 (Stabilize)

Verification, not closed, and not complete. The world part (spaces.off_land(), fact room.off_land; sides.json schema 2 records `off`)
is on origin/main 0d0c5365d3 and inside the release bake of bake1218b (b8e0ca24d7, 2026-12-18 11:53) (merges 23b97e3051 .. 57db34cd0e, branch fix/957-storey-off-land-1217 @ f14cde95f6; `Refs:` only, so no
`landed:`: capture by id). Review: <storage>/ticket-analysis-1216/review-957.md.
Look at: 6169, 14411 and 17768 eyes view, each storey's kit closed on its own floor; side_closers_census own_off_line 0 on 6169,
14411, 17767-17769. Left open in this record: the frame rooms 9175, 14410, 18761 south and 18548 east have another cause, not touched;
a pass on the world rooms does not close them.
Capture rooms: 6169, 14411, 17768

## Audit 2026-12-20

Recorded verified ancestor `f14cde95f6` (on `origin/main` in `bake1218b`) and staged `shots` for picture verification.

## Request link 2026-12-22

found by a census while building FIX.951; no player reported it (requests none. dropped FIX.951, which held camera unclear: the text of FIX.951 names FIX.922; say whose request it is with task_index.py set FIX.951 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): Room 6169's four pictures are all too dark to judge its sides (mean brightness 6-20 of 255): play-north, play-south and overview are almost black with only the lit floor patch faintly readable, and close crops off the south wall and is still dim. No eye-height views from inside any of the three rooms' sides were supplied (all pictures are overhead/play/overview/close shots), and the fix note itself asks for 6169:eyes:0, 14411:eyes:0 and 17768:eyes:0. 14411 and 17768 look enclosed from above, but 6169 cannot be judged and the whole-room eye-height views are missing.
Missing view: rooms 6169, 14411 and 17768, all sides at eye height from inside, in full light: 6169:eyes:0 (cellar, bright enough to read the walls), 14411:eyes:0 (tower) and 17768:eyes:0 (storey)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
