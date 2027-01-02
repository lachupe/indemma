---
id: "MAPEDIT.1854"
kind: "mapedit"
status: "open"
priority: "P3"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {}
---

# MAPEDIT.1854 — Caras Galadhon: the ground sinks back at 22014, 22011, 22009 and 21994 to 21996 where the words climb to the hill's crown

## Request

Request: the ground sinks back at 22014, 22011, 22009 and 21994 to 21996 where the words climb to the hill's crown (found while building the hill of 21969)
Rooms / stable keys: 22014, 22011, 22009, 22010, 21994, 21995, 21996 in Caras Galadhon (space:lorien)
Expected result: the ground keeps rising along the path the words climb, up to a level crown, and falls again on the far side

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- Along every walked way the words call a climb, the ground of the next room is higher, never lower, until the crown.
- 21996, 22010 and 22009 stand on the crown.
- Everything that stands on the ground there (fountain, stream, pavilion, trees, stairs) still meets it, and no way is steeper than the hill's own limit.

## Validation

Capture rooms: <room numbers for manual entries>
Use the reported camera for its room when available. Specify the relevant side and a view of the entire room.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Fact and owner: <the hand row this edit writes and the tool that owns it, e.g. room.hand_position: tools/place_by_hand.py>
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
