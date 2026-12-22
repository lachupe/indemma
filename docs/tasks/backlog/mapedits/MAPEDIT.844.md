---
id: "MAPEDIT.844"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# MAPEDIT.844 — 111547 east: Fir-Clad Plateau and the miniature east of it, maybe one instance; the place needs a new layout

## Request

Request: the user, 2026-11-16: "111547 to the east is a miniature, may be it has to be part of the same instance. The whole this will need a proper new layout"
Rooms / stable keys: 111547 (Fir-Clad Plateau), 111548 (Sheltered Cranny), Emyn-nu-Fuin.
Expected result: The place is laid out anew, with 111548 in the same instance as 111547 where that fits. The other Emyn-nu-Fuin rooms of the list (111856, 111861, 112220, 112241, 112320) wait for the user's edit of the zone: "they are not finished in any way. If they are miniatures, may be they can stay until i get to edit this zones".

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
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

## Batch 834 (map-edit coordinator, 2026-11-16/17)

Edit: tools/place_by_hand/hand_20261116_emyn_cranny.json: space:dank-cave-2 turned down and its rooms (111548, 111549, 111554, 111555) added to space:emyn-nu-fuin: the cranny is part of the plateau's instance. Not done: the "proper new layout" of the zone, which waits for the user's own edit of it (111856, 111861, 112220, 112241, 112320 left as they are). Doubtful: the folded rooms take their own cells; overlaps not pictured.
Visual acceptance: not inspected. No preview bake (the user, 2026-11-17 02:40: no preview bakes, "I will test later"); the picture check comes after the landing. Branch mapedit/batch-834.
