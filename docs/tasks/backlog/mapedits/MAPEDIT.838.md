---
id: "MAPEDIT.838"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# MAPEDIT.838 — 77054: the rooms north and west are part of the instance, not a miniature

## Request

Request: the user, 2026-11-15: "77054 north should not be a miniature, part of the instance, west too."
Rooms / stable keys: 77054 and the rooms north and west of it (tools/entrance_report.py: door 77054:west, nothing to stand in).
Expected result: The rooms north and west of 77054 belong to the instance; no miniature there, no door standing free at 77054's west side.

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

Edit: tools/place_by_hand/hand_20261116_savage_garden.json: space:ruins-of-a-keep (11 rooms, 5 storeys) and space:a-ruined-stable turned down; their rooms are rooms of the Savage Garden instance. Undo: drop the spec's lines.
Visual acceptance: not inspected. No preview bake (the user, 2026-11-17 02:40: no preview bakes, "I will test later"); the picture check comes after the landing. Branch mapedit/batch-834.
