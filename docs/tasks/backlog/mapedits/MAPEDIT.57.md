---
id: "MAPEDIT.57"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.57"
owner: "unassigned"
closed: "2026-10-18"
---

# MAPEDIT.57 — Layout batch E: the lake shore 8490, the tree 22735 over 8425, the river trail 8202

## Request

Request: the user, 2026-10-17 (layout batch L10, L11, L12; K10, K11, K12): 8490 to storey 0 next to the lakes north of 8489; "it must be above 8425" for 22735 In a Tree; 8202 "trail should look like a trail afterwards, more gentle"
Rooms / stable keys: 8490 Beneath the Trail mume:7620099, 8489 A Mountain Lake mume:14097573, 8491 Under the Mountain (the cave behind 8490), 8492/8493 A Small Sidetrail; 22735 In a Tree mume:15636655, 8425 Small Forest mume:6719173; 8202 Trail along a River mume:3067970 with 8201 and 8203
Expected result: 8490 on storey 0 in the north half of 8489's cell (450,-51), the cell north of it being held by Trail 8459 and 8462; 22735 stacked a storey over 8425 at (468,-61); 8202 pinned at 113.5 (+6)

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: the layout batch (MAPEDIT.53-58), worktree height-step4, one found refresh, one bake, one gate (step4.md)
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/overlays/spaces.json (8489, 8490, 22735 lines), data/world/terrain_facts_hand.json (height pin 8202); spec tools/place_by_hand/layout_batch.json
Undo: drop the layout-batch lines of those three rooms and the pin of mume:3067970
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
Status / next action / blockers: written on height/step4 (layout batch); the bake and the user's eye pending

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

Closed 2026-10-18: the user looked in the game ("done").
