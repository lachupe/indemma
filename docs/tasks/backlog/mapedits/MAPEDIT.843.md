---
id: "MAPEDIT.843"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# MAPEDIT.843 — 11091 north: Underwater joins the Watery Cave's instance; the way in is the exit down from the water above

## Request

Request: the user, 2026-11-16: "11091 should be part of the instance together with room to the north. The entrance is the exit down from above, on the water. A bit different problem, but there is at least pointer showing downwards"
Rooms / stable keys: 11091 (Underwater), 11090 (Watery Cave, space:watery-cave-2), the water room above 11091.
Expected result: 11091 and 11090 are one instance; its entrance is the way down from the water room above (a pointer downwards stands there today).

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

Edit: tools/place_by_hand/hand_20261116_watery_cave.json: space:watery-cave-2 adds Underwater 11091, front 11072 down (the way down from On a Flat Rock on the river). found.json's L-4 move of 11091 under 11072 falls away with it (the landing's found refresh). Undo: drop the spec's line.
Visual acceptance: not inspected. No preview bake (the user, 2026-11-17 02:40: no preview bakes, "I will test later"); the picture check comes after the landing. Branch mapedit/batch-834.
