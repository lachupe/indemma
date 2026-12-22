---
id: "MAPEDIT.1321"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# MAPEDIT.1321 — An Old Cottage by the River 110813: a bigger room so its ruined cabin stands in it

## Request

Request: the user, 2026-12-01, via the Coordinator, choosing among three ways to stand the Rundown Entryway's front (a Ruined_Cabin,
tools/place_by_hand/house_waves.json, refused in s1130k: "another's land under it (a walk, water or a stand area)"): "1 fine", meaning
option (b), a bigger room for 110813 so the cabin's seat inside it fits clear of the walks.
Rooms / stable keys: 110813 An Old Cottage by the River (Lorien Surroundings, cell 396,-157; exits n, s, e, w); 110756 A Roughly Tumbled
Slope north of it; the river 110836 south, 7.6 lower.
Expected result: the ruined cabin stands in 110813 (its front south), the room's four ways kept.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: tools/place_by_hand/hand_mapedit.1321.json: 110813 one cell -> [1.0, 1.5] (half a cell north), 110756 one cell ->
its north half [1.0, 0.5]. North because the words put the building "nested in a wind-sheltered nook" below the slope, and the river lies south.
Undo: drop both lines of the spec (tag hand-mapedit.1321) from data/overlays/layout_hand.json.
Undo restores: both rooms one whole cell, as MMapper places them.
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

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
