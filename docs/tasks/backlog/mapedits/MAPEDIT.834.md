---
id: "MAPEDIT.834"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# MAPEDIT.834 — 103769 south: the chapel instance is drawn as a hut, give it a chapel as its entrance

## Request

Request: the user, 2026-11-15: "103769 is nice. Its a chapel, and could actually use some chapel icon instead of the hut. But otherwise it seems there is an instance to the south, with a building as entrance. Its an important place, also, worth drawing."
Rooms / stable keys: 103769 Glade of Darkness, its south way into the instance (tools/entrance_report.py: door 103769:south, nothing to stand in; drawn as a hut inside the room).
Expected result: The way south shows a chapel (the place's entrance piece a chapel, not a hut), standing at the room's south side.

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

Edit: tools/place_by_hand/hand_20261116_dark_chapel.json: space:a-dark-forest-chapel an instance with icon `chapel` (model assets/props/meshy-mapedits/Dark_Chapel.glb), front 103769 south, its way-in piece at the room's south side (place and size as the Dark Chapel at 4668, space:the-dark-hall). Undo: drop the spec's line and apply.
Visual acceptance: not inspected. No preview bake (the user, 2026-11-17 02:40: no preview bakes, "I will test later"); the picture check comes after the landing. Branch mapedit/batch-834.
