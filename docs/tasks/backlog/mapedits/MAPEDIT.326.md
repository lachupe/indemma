---
id: "MAPEDIT.326"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# MAPEDIT.326 — Below the Cliff Wall (17155-17159): an instance, not a miniature

## Request

Request: The user, 2026-11-04: "17155, 17156, 17157, 17158, 17159 - this got to be an instance instead."
Rooms / stable keys: space:below-the-cliff-wall: 17155-17159 (17155 +0.73, 17160 +2.88 off the land in FIX.366).
Expected result: These rooms become an instance instead of a miniature on the slope. Was FIX.366 cause B.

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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_below_the_cliff_wall.json: the rules' place of the flooded cavern (17155-17159) is drawn as an instance, not a miniature on the slope. Its ledge, Below the Cliff Wall 17160, belongs to the same rules' place and goes into the instance with them: its ways to the Anduin are 11-12 cells long and its MMapper cell is taken, so it cannot stand in the world. The rules' nested cave of the four rooms down from 17155 (space:an-underwater-passage) is rejected so the five rooms are one instance. Undo: drop the spec's line and apply again. Visual acceptance: pending.
