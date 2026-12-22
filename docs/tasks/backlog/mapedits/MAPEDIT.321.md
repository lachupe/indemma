---
id: "MAPEDIT.321"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# MAPEDIT.321 — Door of 8437 Trail at a Cave stands far under the water beside it: read the room text first

## Request

Request: The door of 8437 stands up to 6.9 units under the water beside it (cave mouth beside the hand stream RV.1). Read the room text FIRST: some MUME doors really are under water and lead to an air-bubble room, so a door below its water can be right. The bank check (water_verdict R1/R2) no longer counts door thresholds, so this is not a check debt; it is what is seen.
Rooms / stable keys: 8437 Trail at a Cave (beside RV.1 from lake 8487, Broken Trail 8441/8443)
Expected result: The cave mouth stands at its trail, with the stream dropping below it, or is under water only if the text says so.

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

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Left 2026-11-19: no hand line written. The cave mouth of Trail at a Cave 8437 ("Looking behind a boulder that has fallen down on the trail, you see a dark cave"; the steep cliff is to the SOUTH, the cave Dark Dry Cave 8438 north) should stand at the trail's floor; where its door sits against the stream RV.1 is only seen on a bake picture, and the door's threshold follows the bake's floor (code), so a hand height here would be a guess. For the pack's bake pictures.
