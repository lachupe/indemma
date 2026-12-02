---
id: "MAPEDIT.1148"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
stage: "fixing"
branch: "mapedit/emyn-heart"
stage_note: "verification 2026-12-01: failed, see the record"
---

# MAPEDIT.1148 — Emyn-nu-Fuin heart: 27 rooms in the gap, the rest split into instances, each canyon its own

## Request

Request: the user, 2026-11-22: lay out the heart of Emyn-nu-Fuin in the free gap; caves and tunnels are instances, "every canyon as its own instance".
Rooms / stable keys: the 108 rooms of space:emyn-nu-fuin; ways 111468, 111674, 111718, 111763, 112085, 112132.
Expected result: <what should change in geometry/presentation>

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

## Study and edit (2026-11-22)

Request: the user, 2026-11-22: find the graph of the Emyn-nu-Fuin heart and fit its outside into the free gap; "every canyon as its own instance"; "the plan is solid with populating the gap, splitting instances, working on terrain". The coordinator told the session not to do the final bake: prepare a branch and hand it over.
Evidence: storage/emyn-study (graph, levels, border readings, canyon fitter).
Edit: tools/place_by_hand/hand_20261122_emyn_heart.json. space:emyn-nu-fuin (108 rooms) is turned down. 27 open rooms stand in the gap's 27 free cells (x 588-598, y -69 to -66), no neighbour moved. The other 81 rooms are ten instances: Morass 11, Gully and Ravine 9, Deep Fissure 6, Black Canyon 9, Webbed Way 4, Foul Nest 4, Spider Deeps 24, Fir-Clad Plateau 9, Sheltered Cranny 4, Small Cave 1. hand_20261116_emyn_cranny.json no longer adds to the old space.
Undo: revert the branch's commit (the spec, its applied list, the 1116 spec and layout_hand.json).
Known exits that do not meet on the surface: 112132 west to 111843 (one way, lands one cell diagonally) and the map's own twist 111868 east to 111846. Seven inside the instances keep their old drawn offsets (111478/111535, 111530/111531, 111537/111562, 111553 south to 111542); the instances' own layouts are not redone here.
Not in this branch: the terrain (cliff line, shelf drop, the visible dry crack), the mouths, the instance interiors.
Needs at landing: found refresh by its writer, props bake, world bake. Nothing was baked or captured: the look is unverified.

## After the landing (2026-11-23)

The first pictures showed a rock wall at 111468 east. Cause, this spec's: every new space had icon `cave`, and EdgeWays `_portal_facts()` counts a place as a cave by that icon, so DoorLook.mouth_of() gave the open Morass's front way an `outcrop` the land stage raised. The five open-air places (Morass, Gully and Ravine, Deep Fissure, Black Canyon, Fir-Clad Plateau) now have icon `path`, the icon the old instance had. Branch mapedit/emyn-open-places. Not baked: the wall's removal is unverified until the package's pictures.

## Upper pass: three long lines stay (2026-11-23)

The upper mountain pass (111421, 111422, 111423, 111425, 111426, 111427, 111428) stays where it is on main. Its three ways up keep their long exit lines: 111377 to 111428, 111418 to 111421 and 111420 to 111423, each landing 5 cells south.

A move of the whole block 2 cells north was tried on branch `mapedit/emyn-pass` (571e31e0e, kept on origin as the record, not landed). It is the only distance that works: 1 cell keeps the lines and 3 runs into 111379. It removed the three lines with no new line, but it failed on the land:

- 111421's text puts it "between steep cliffs", so the bake wants a 9.6-unit cliff on its north side. At +2 only one free cell remains for that cliff, and the bake left a sharp pyramid of ground beside the room.
- A hand crest in the free cells (never committed) did not cure it: a sharp point of 32.2 stayed beside ground of about 24.
- On main the same cliff has room and reads as a broad rock wall, which matches the text.

Possible later choice for the user: make the 7-room pass an instance with its three ways up as entrances. The lines would go and the land would stay as on main, but the pass would no longer be visible on the outdoor map. Not done.

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check: no room of the Emyn-nu-Fuin heart was captured

Look at: the 27 gap rooms of Emyn-nu-Fuin and each canyon's instance entrance

Pictures:

Capture rooms: 1148

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: the capture shows room 1148, a stream between walled fields with a bridge, not the Emyn-nu-Fuin heart; 1148 is the ticket number, not a room of the gap, so the 27 rooms and the per-canyon instances are not shown (failed once before).

Look at: the Emyn-nu-Fuin heart: 27 rooms in the gap and each canyon its own instance; capture with the zone's real room ids

Pictures:
