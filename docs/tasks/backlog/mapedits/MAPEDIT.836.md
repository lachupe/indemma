---
id: "MAPEDIT.836"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# MAPEDIT.836 — 117432: place between its west and east rooms, one piece with two entrances

## Request

Request: the user, 2026-11-15: "117432 is an exception and could stand right in the middle of two rooms. It has exits west and east. It could also use a model reflecting this and the fact that there are two entrances."
Rooms / stable keys: The place west of 117432 (tools/entrance_report.py: door 117432:west), entered from its west and east rooms.
Expected result: One piece standing on the border between its two entrance rooms, with an entrance on each side; a model with two entrances (a model request if none fits).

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

Edit: tools/place_by_hand/hand_20261116_fallow_farmhouse.json: space:simple-farmhouse front 117432 west, its piece at (216.5,-64) with assets/props/meshy-mapedit-models/Village_Hamlet_Two_Entrances.glb (two passages); the other way 117423 east draws no piece. Doubtful for the picture check: the other entrance room 117423 stands in the tiny miniature space:farm-track beside 117432, and the model is stone where the farmhouse words say log walls (a log farmhouse with two doors would be a new model request).
Visual acceptance: not inspected. No preview bake (the user, 2026-11-17 02:40: no preview bakes, "I will test later"); the picture check comes after the landing. Branch mapedit/batch-834.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> Similarly broken as that ticket with instance in between. But in this case we even have 2 icons. Could it be that this place consists of two instances? It should be merged into one. One icon placed in the middle. And the ground is failing - goes transparent in the world hosting the instance icon

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the two icons were two places: the farmhouse instance (space:simple-farmhouse, from batch 834) nested in the rules' displaced patch space:farm-track (the track, crops, barn, back fields and farmhouse, nine rooms). Merged into one: space:farm-track is an instance with two ways in, Farm Track 117421 east (front) and Fallow Fields 117432 west (into the lean-to); the two rooms stand side by side (216,-64 / 217,-64) and both ways point at the line between them, so the one two-entranced piece (Village_Hamlet_Two_Entrances, the space's model) stands on that line (216.5,-64), the second way look none; the farmhouse's own space turned down (its rooms are rooms of the farm instance). Spec tools/place_by_hand/hand_20261116_fallow_farmhouse.json (rewritten, applied with --force: it replaced its own older entry). Undo: restore the spec from git and apply with --force. Left 2026-11-19: needs code: "the ground is failing - goes transparent in the world hosting the instance icon" (the land under a piece that straddles two rooms), filed FIX.566; not a hand edit. Trial batch (../storage/mapedit-batch/c3-pack1119): one way in with the model at (216.5,-64), the second look none, the farmhouse rooms in space:farm-track, arrows 211 -> 211. Visual acceptance: pending.
