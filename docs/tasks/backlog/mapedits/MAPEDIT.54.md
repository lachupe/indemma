---
id: "MAPEDIT.54"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.54"
owner: "unassigned"
closed: "2026-10-18"
---

# MAPEDIT.54 — Layout batch B: the cliff below the ledge (8570 squeezed into 8571's cell, 8569 and 8551 the free cell east)

## Request

Request: the user, 2026-10-17 (layout batch L2, K02 the cliff below the ledge): "8571 to 8570 must stay on the same side of the valley. Squeeze into the same room, the 8571. 8569 and 8551 take the free space to the east, one room. The ledge room then naturally has exit down leading to the room northwards to 8563."
Rooms / stable keys: 8571 North of a Huge Rock, 8570, 8569 In the Mountains, 8551 Below a Ledge, 8563 Dark Valley (north of the free cell)
Expected result: 8571 (south half) and 8570 (north half) in cell (451,-47); 8569 and 8551 halves of the free cell (452,-47); 8551 down meets 8563 in the cell north of it, no jump

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: the layout batch (MAPEDIT.53-58), worktree height-step4, one found refresh, one bake, one gate (step4.md)
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/overlays/spaces.json (positions and sizes of the four rooms); spec tools/place_by_hand/layout_batch.json
Undo: drop the lines tagged (tools/place_by_hand.py, layout-batch) for these four rooms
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
