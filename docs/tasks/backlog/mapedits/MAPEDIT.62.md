---
id: "MAPEDIT.62"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.62"
owner: "unassigned"
closed: "2026-10-18"
---

# MAPEDIT.62 — Southern Mirkwood (114042, 69 rooms): not an instance

## Request

Request: The user, standing at 114042 Muddy Hole (Southern Mirkwood), 2026-10-18: "Mmmm This whole piece doesn't have to be an instance. it fits well into the map as is, i think".
Rooms / stable keys: space `enclosed:mume:14372299` (rule S-11 enclosed, rule name "Stagnant Swamp in a Forest"), 69 rooms by map id 114042..(MMapper x 490-507, y -158..-155, z 0); anchor 114034, entered east into 114042; footprint cells (490,-156) (491,-156) (490,-155) (491,-155).
Expected result: the 69 rooms stand on the world grid at their MMapper cells; no portal at 114034 east; no instance frame. Three nested spaces inside it (`cave:mume:13520380` 6 rooms 114082-87, `cave:mume:344782` 1 room 114088, `cave:mume:5477613` 12 rooms 115130..) stay and now stand in the world as miniatures/stairs on their own.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: alone; branch height/unspace, worktree .claude/worktrees/unspace.
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: `data/overlays/spaces.json` spaces[`enclosed:mume:14372299`] = {state: rejected, origin: hand, evidence: the user's words}; `data/overlays/found.json` refreshed with the story off (MUME3D_HEIGHTS=/nonexistent): `found run`, accept of the one `placed` entry for this space (fit -> null), `bake-input`. Diff: the space's bake entry and its portal gone, 3 nested spaces added, 6 rooms 114082-87 placed in bake positions, bake held 9674 -> 9624, layers hash. The 2 other open `placed` entries (cave:fp:ef1d3f84db63, house:mume:12052673) were NOT accepted (not this change).
Undo: revert the commit; or delete the spaces.json entry and rerun found run, accept and bake-input.
Undo restores: the rule's enclosed space with portal at 114034 east, 50 rooms fitted at [3,0,12,12] scale 0.667.
Dependencies / unresolved choices: none. The area needs a new bake (69 rooms become ground); the bake worker folds it in.

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: no collisions: none of the 69 rooms shares an MMapper cell with another room, none is in the bake's displaced positions, no displaced room lands on their cells. Acceptance: the user walks 114034 east into 114042 on the world grid with no portal.
Focused checks / batch quick gate: architecture_smoke, found_fresh_smoke, mapedit_block_smoke (see the handoff message).
Found refresh: completed by this branch as found.json's writer for this change only.
Visual acceptance: not inspected.
Branch / SHA / dirty paths: height/unspace (from height/step4 09b8560eb); spaces.json, found.json, this ticket and indexes.
Status / next action / blockers: needs a bake of the area, then the user's look.

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

Closed 2026-10-18: the user looked in the game ("done").
