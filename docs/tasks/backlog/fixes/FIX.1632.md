---
id: "FIX.1632"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Graphics"
verification: {"visual": "A textured stone wall stands at 11502, 11503 and 11576 where the smooth blocks were"}
topic_plan: "self"
fast_check: "test_side_stones"
deep_check: "trial bake pictures of Tharbad and a field"
implementers: ["8a4720e5-4b8c-5511-b19f-daf42d23a017", "Graphics"]
stage: "in-progress"
branch: "fix/field-wall-model-1632-1224"
worktree: "mume3d-roadbree"
assignment: {"session": "8a4720e5-4b8c-5511-b19f-daf42d23a017", "name": "Graphics", "machine": "archalpha", "worktree": "mume3d-roadbree", "branch": "fix/field-wall-model-1632-1224", "started": "2026-12-24T09:01:07Z"}
---

# FIX.1632 — The code-made low wall of smooth round stones (drystone_wall) still stands, round Tharbad's houses and elsewhere: replace it everywhere with a modelled, textured wall
## Goal and scope

Request: the user, 2026-12-24, on a Tharbad picture, sent by House kit on the board (266e905e8c8d): "On you last screenshot - I thought we got rid of this procedural wall! Assign this to graphics session" and "i always thought we wanted to replace it with better (even existing) models"
Outcome: no wall is built from separate drawn stones any more, in towns and in fields; the bake lays the installed textured wall model in its place. Line, height, openings, hidden ways and the give-way in side view stay
Depends on: the coming bake (merge/next-bake-1224-housekit); lands with the bake after it
Constraints: ADR 0331 (the bake names the model, the game only draws it), ADR 0454 (muted, worn), docs/contracts/bake-rules.md

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Pictures of 11502, 11503 and 11576 show a textured stone wall, no smooth coloured blocks.
- A rule test: the bake lays no `block` stones for a dry-stone or ruined wall, and what it lays shuts the same line and leaves the same openings.
- Triangles and instances of the walls, before and after, are recorded.

Capture rooms: 11502, 11503, 11576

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

## Request and first findings, 2026-12-24

The user, 2026-12-24, on a Tharbad picture: "On you last screenshot - I thought we got rid of this procedural wall! Assign this to graphics session". Seen from 11502 (round the two houses across the street), 11503 and the east end of the landing 11576; pictures in storage/topics/drystone-wall-1224 (closeup.png first). What it is, by reading the code, not yet proved on these very pieces: the bake's side course drystone_wall (bake/side_pieces/side_compose.py FAMILY_KIND wall, FIELD_WALL, TOWN_EDGE_KINDS low_wall), single stones drawn in the game from shapes (src/runtime/world/side_draw.gd, piece kind wall) in flat colours with no texture. A modelled, textured wall is already installed and only listed in data/props/imported_pieces.json, no code or data names it: props/meshy-urgent/Dry_Stone_Field_Wall_Run and Dry_Stone_Field_Wall_Broken; docs/current/room-rendering.md says why elven towns have their own low wall model instead. Wanted: this drawn wall appears nowhere any more, in towns and in fields. Keep each wall's line, height, openings, hidden ways and its give-way in side view. First a census of the sides that lay it, then one replacement by rule. Tharbad's house plots should wear the town's own stone: House kit is working there on feat/tharbad-finish-1224 (city wall, gate tower, street walls) and leaves this wall to Graphics. Whether a bake is needed depends on the way chosen: a drawing-only swap of the course for the model would need none.

## The user's direction, 2026-12-24

"Not sure, i always thought we wanted to replace it with better (even existing) models". So: a better model, an installed one is fine. No earlier decision to replace this wall was found in the tickets searched (find and list by words, not every record).

## The user's decision 2026-12-24, Tharbad

On 'the model is a rough field wall. That suits farmland, but Tharbad is a city of cut stone ... A cut-stone version for towns would need a new model' the user, 2026-12-24: 'Let House kit session choose what to draw there then'. So House kit names the wall for Tharbad; Graphics lays the field wall elsewhere and gives the bake one place where a town's wall model is named.

## Performance and looks, the user 2026-12-24

The user, 2026-12-24: 'When replacing such models, keep performance in mind. We need LODs, we need looks'. Every replacement records triangles near and far, instances and draw calls before and after, and has working distance levels.
