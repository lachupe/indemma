---
id: "FIX.2539"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-lorien"
verification: {"scenario": "no timber lookout at the fountain"}
topic_plan: "self"
fast_check: "test_lorien_rooms"
deep_check: "the picture at 22010"
review: {"reviewer": "lorien-reviewer-3", "model": "opus", "day": "2027-01-02", "sha": "5eef7dc51478", "verdict": "land", "check": ["test_way_placement.py", "test_lorien_rooms.py"], "source": "fresh agent, hold at 05e03ebcb1 then land at the tip; record, pictures and a walk owed after the bake", "topic": {}, "recorded_by": "5c235dbf-c890-43d7-a356-d05fe72d88a6"}
implementers: ["5c235dbf-c890-43d7-a356-d05fe72d88a6", "bugs-lorien"]
stage: "handed-over"
branch: "mapedit/lorien-bake-0102@5eef7dc514"
worktree: "mume3d-bugs-lorien-0102"
stage_note: "Needs a bake (the one after bake0102); reviewed land. Landing gate against aac63a04ea: 4 of 5 smokes, 43 of 46 python modules. The three python reds are red at aac63a04ea too (test_hand_layers Lore Stairs 37762, test_old_kit_list, test_tools_conventions whole_floors.py); old_kit_smoke found no wall_facts.bin there, which a bake writes. Owed after the bake: 22009 up and 22016 down are arrows in ways.json.gz, a picture from 22010 and 22016, one walk up and down."
assignment: {"session": "5c235dbf-c890-43d7-a356-d05fe72d88a6", "name": "bugs-lorien", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-bugs-lorien-0102", "branch": "mapedit/lorien-bake-0102@5eef7dc514", "started": "2027-01-02T12:11:45Z"}
---

# FIX.2539 — A plains lookout on a ladder stands beside the fountain 22010 in Caras Galadhon
## Goal and scope

Request: a crude platform on a ladder by the pool (list of FIX.2533, picture lorien-22010.png)
Outcome: nothing of rough brown timber stands beside the white fountain
Depends on: none
Constraints: a room's words decide the look
Cause: not found yet; the scene is being asked which node it is.

Fact and owner: props of a room

## Acceptance

- No lookout, ladder or rough timber deck stands between the fountain 22010 and the pavilion 119481.
- The pavilion, the fountain and the board of 22009 stay.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Cause, 2027-01-02

No prop: the scene dump names it 22009/Ground/Ascent/Pieces/Way/Timber. It is the way up of 22009 to 22016 (On the Wooden Stairs), drawn by the ground way builder as a timber ladder with a landing in the room's north-east corner. The words say that way is the small stair running up the trunk, and the city already draws that stair round the great tree (CityBatches.trees(), the row with stair). So one way is drawn twice, and the body walks to the wrong one. Fix: a way the city draws gives its foot to the room's anchor and the room draws only the arrow there, as the city's gate already carries its door by the gates row of mallorn_frames.json. ground_piece.choose() has no hand kind for a way another thing draws, so this changes bake/ways and the anchor: bake branch.

## Fix 2027-01-02

A hand place of a way may say drawn_by: city; both ends of that way are then an arrow with no piece and no opening. Rows on 22009 (foot of the stair) and 22016 (head; the city is drawn round its space too, 18 m lower, so its ladder hung beside the stair as well). Owed after the next bake: the two records are arrows, a picture from 22010 and one from 22016, and a walk down from 22016.

## Independent review 2027-01-02 · 5eef7dc51478 · lorien-reviewer-3

- reviewer: lorien-reviewer-3
- model: opus
- day: 2027-01-02
- sha: 5eef7dc51478
- verdict: land
- check: test_way_placement.py, test_lorien_rooms.py
- source: fresh agent, hold at 05e03ebcb1 then land at the tip; record, pictures and a walk owed after the bake
- recorded_by: 5c235dbf-c890-43d7-a356-d05fe72d88a6
