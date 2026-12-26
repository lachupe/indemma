---
id: "FIX.1792"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"scenario": "way_models_walk_smoke: porch lamps hang over their door leaves; after the bake 105226, 8020 and 8344 walk in at their window"}
topic_plan: "self"
fast_check: "way_models_walk_smoke porch lamp line"
deep_check: "a map-wide rule test that the window and the door leaf are at one spot, after the bake"
stage: "in-progress"
branch: "claude/fix-1757-1792-fronts-0f35dd"
worktree: "fix-1757-1792-fronts-0f35dd"
stage_note: "lamp half built; window half waits for the lead"
assignment: {"session": "02145e90-a40a-4b1b-9bf0-f117c511578b", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1757-1792-fronts-0f35dd", "branch": "claude/fix-1757-1792-fronts-0f35dd", "started": "2026-12-26T08:47:33Z"}
implementers: ["02145e90-a40a-4b1b-9bf0-f117c511578b", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
review: {"reviewer": "fresh Opus subagent", "model": "opus", "day": "2026-12-26", "sha": "9d54eeb03f", "verdict": "land", "check": ["way_models_walk_smoke"], "remaining": "the bake's window at the door leaf (85 of 167 leafed fronts differ): leaf offset per model in data/model_doors.json, the window keeps its one writer, the seat stands the model so the leaf lands on it; 105226, 8020, 8344 green after the bake; do not close", "source": "independent review 2026-12-26, run fix-1757-1792-fronts-1226-1226-103752-1429816", "topic": {}, "recorded_by": "02145e90-a40a-4b1b-9bf0-f117c511578b"}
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
