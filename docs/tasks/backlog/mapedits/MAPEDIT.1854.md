---
id: "MAPEDIT.1854"
kind: "mapedit"
status: "open"
priority: "P3"
area: "geometry/presentation"
renamed_from: []
owner: "bugs-lorien"
verification: {"visual": "the path climbs to a level crown at 21996, 22010 and 22009"}
topic_plan: "self"
fast_check: "test_hillside"
deep_check: "the rooms seen after the bake"
stage: "in-progress"
branch: "mapedit/lorien-bake-0102"
worktree: "mume3d-bugs-lorien-0102"
assignment: {"session": "5c235dbf-c890-43d7-a356-d05fe72d88a6", "name": "bugs-lorien", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-bugs-lorien-0102", "branch": "mapedit/lorien-bake-0102", "started": "2027-01-02T12:47:18Z"}
implementers: ["5c235dbf-c890-43d7-a356-d05fe72d88a6", "bugs-lorien"]
review: {"reviewer": "lorien-reviewer-7", "model": "opus", "day": "2027-01-02", "sha": "2d4c6a41d5c5", "verdict": "land", "check": ["test_lorien_rooms.py"], "source": "fresh read-only agent started by bugs-lorien, wrote none of the code; merge 01516e9426 and commits 1279b27e24, 2d4c6a41d5 on mapedit/lorien-bake2-0102, on top of lorien-reviewer-6's land at 70083b157c", "topic": {}, "recorded_by": "5c235dbf-c890-43d7-a356-d05fe72d88a6"}
---

# MAPEDIT.1854 — Caras Galadhon: the ground sinks back at 22014, 22011, 22009 and 21994 to 21996 where the words climb to the hill's crown

## Request

Request: the ground sinks back at 22014, 22011, 22009 and 21994 to 21996 where the words climb to the hill's crown (found while building the hill of 21969)
Rooms / stable keys: 22014, 22011, 22009, 22010, 21994, 21995, 21996 in Caras Galadhon (space:lorien)
Expected result: the ground keeps rising along the path the words climb, up to a level crown, and falls again on the far side

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- Along every walked way the words call a climb, the ground of the next room is higher, never lower, until the crown.
- 21996, 22010 and 22009 stand on the crown.
- Everything that stands on the ground there (fountain, stream, pavilion, trees, stairs) still meets it, and no way is steeper than the hill's own limit.

## Validation

Capture rooms: 21996 22010 22009 21994
Use the reported camera for its room when available. Specify the relevant side and a view of the entire room.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Fact and owner: <the hand row this edit writes and the tool that owns it, e.g. room.hand_position: tools/place_by_hand.py>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: <expected result met, outstanding issue or not checked>
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Cause, 2027-01-02

The hill of MAPEDIT.1828 (commit 3e75ad95d0) ends at 22014 and 22011 on purpose, so that everything round it stays at the town's own ground. Going on to the crown is stopped by the stream, not by the hill. The path climbs to 1.05 m at 22013, so the crown (21996, 22010, 22009) must be about 1.6 m high. 22010 holds a level fountain and touches the pavilion 119481, the home 22009 touches the stream 22008, and the pavilion touches the stream too. The words have the stream leave the crown and hurry down the slope (22008, 21972, 21973). But frame_land.make() gives a water body one level (height = min(floor, body level) less the bed) and frame_hill.lay() skips every water point, so a stream room on the hillside would be a level ditch 1.6 m deep below its walker. 22009 would have to fall 1.6 m within half a room (grade 0.2, limit 0.175) at the foot of the great mallorn. Raising only 22014, 21994 and 21995 would move the dip to the fork 21996, which the words call the crown, and make it worse. Left: streams that run down a stated hillside (own ticket), then the crown as one statement in data/overlays/layout_hand.json, and the stair of the great mallorn and the tree ladders of 21982, 21986 and 21997, whose feet data/house_kit/mallorn_frames.json puts at the town's zero.

## Done, 2027-01-02

Commit 77a8e02812: the crown is level at 1.6 m under 21996 (south half), 22010, 22009 and 119481; the path climbs over 22014, 21994, 21995; every outer edge stays at the town's ground. The stream runs from 22008 over 21972 and 21973 under the bridge 21966. No ladder foot moved: 21982, 21986 and 21997 stay at zero. The lowest 1.6 m of the great mallorn's stair is under the ground, so the arrow of 22009 up moved to where the stair leaves it. Pictures of 21996, 22010, 22009, 21994 are owed after the bake.

## After the first review, 2027-01-02

First review at 77a8e02812: hold. The crown buried all 228 plants of the lawn at 22009 and 22010, because the city writer (tools/house_lab/lorien_city.py) knew only flat ground. It now lifts each plant by the stated hillside; the file is rewritten and only those 228 plants moved (a62edac138; test_lorien_rooms, the lawn stands on the hillside of its town). The great mallorns at the corner of 22009 to 22012 and at the south corner of 22009 stand 1.6 m deep in the crown: their trunks carry the flets, so they stay; look at their feet in the pictures.

## Independent review 2027-01-02 · 70083b157cb5 · lorien-reviewer-6

- reviewer: lorien-reviewer-6
- model: opus
- day: 2027-01-02
- sha: 70083b157cb5
- verdict: land
- check: test_lorien_rooms.py
- source: fresh read-only agent started by bugs-lorien, wrote none of the code; range 5eef7dc514..70083b157c, after lorien-reviewer-5 held 77a8e02812
- recorded_by: 5c235dbf-c890-43d7-a356-d05fe72d88a6

## Merge with the no-bake pack, 2027-01-02

Branch mapedit/lorien-bake2-0102 @ 2d4c6a41d5 holds the bake branch and the no-bake pack. lorien_city.json is generated again: 228 lawn plants 1.6 higher against the pack, nothing else. The bake of 2027-01-02 raised eight path rooms, and the city writer and the miniature's tool took only floor 0 for ground; both now use on_ground(). Open: test_a_rebuild_gives_the_same_model is red on main c625f2ff3c too, because the committed miniature is older than the baked land of 2026-12-31 (0.165 at most, in height); the miniature must be built again after the next bake.

## Independent review 2027-01-02 · 2d4c6a41d5c5 · lorien-reviewer-7

- reviewer: lorien-reviewer-7
- model: opus
- day: 2027-01-02
- sha: 2d4c6a41d5c5
- verdict: land
- check: test_lorien_rooms.py
- source: fresh read-only agent started by bugs-lorien, wrote none of the code; merge 01516e9426 and commits 1279b27e24, 2d4c6a41d5 on mapedit/lorien-bake2-0102, on top of lorien-reviewer-6's land at 70083b157c
- recorded_by: 5c235dbf-c890-43d7-a356-d05fe72d88a6
