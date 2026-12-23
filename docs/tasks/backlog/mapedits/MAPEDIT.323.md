---
id: "MAPEDIT.323"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/house-kit-all-1223"
worktree: "mume3d-fornost-walls-1223"
stage_note: "Reserved by House kit (agreed with Mapedits and Stabilize, 2026-12-24); work starts after the cities package has landed"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-fornost-walls-1223", "branch": "feat/house-kit-all-1223", "started": "2026-12-23T23:56:06Z"}
---

# MAPEDIT.323 — Small Street (Hobbiton 2426-2428): hobbit holes stand inside walled yards; no walls round them

## Request

Request: The user, 2026-11-04, in game on main: "Small street, look correct in game. Except ... the hobbit houses should NOT be surrounded by the walls." Screenshot at East of Hobbiton 2427: the built rooms stand as stone-walled yards with gates.
Rooms / stable keys: space:small-street: 2426-2428 (Small Street, East of Hobbiton), built plates 2425, 2429-2431.
Expected result: Hobbit holes read as holes in the land (doors in a bank or hill), not houses inside walled yards; no wall ring round them. Heights look right as they are.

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
Outcome 2026-11-07 (batch e3-shire, branch mapedit/1107-e3-shire): the two hobbit holes of Small Street, In a Small Hobbit Hole 2430 and A Comfortable Smial 2431, each get a small round Shire house model (hobbit_small_hole_a / _b, the hill with a round door) and their four sides are drawn bounded by nothing, so the stone-walled yard with its gate is gone and the hole stands as a hill in the land (off-screen capture before and after at noon: ring and arches gone round 2431; 2430 keeps one short piece of the pet store's own wall beside it). Heldor's Clothes Emporium 2425 and Tembur's Pet Store 2429 are shops, not holes, and keep their walls; heights untouched. Spec tools/place_by_hand/hand_20261107_e3_shire.json (rooms map:2430, map:2431: fields house_model + boundaries). Undo: drop the two room lines from the spec (or those fields from layout_hand.json) and apply again. Visual acceptance: pending.
Outcome 2026-11-07 round 2 (batch e3-shire, branch mapedit/1107-e3-shire; corrects the line above): 2431 stands as a hill with no wall ring (all four sides none). 2430: west, north and east are none; its south side (the hidden door to Small Street) keeps the street's stone wall and gate, because map_presentation.gd boundary() turns a "none" on a door side back to stone and no hand data (door_looks too) avoids it: the spec's south "none" is dropped (it did nothing). Pet store 2429: the hole's "none" had mirrored onto the shop's east wall (hand_none()); the spec now states 2429 east "stone", which restores it. Left: 2430's street wall and gate, the model's own round door as the way in (FIX.389: a hand none on a door side of a house_model room). Undo: drop the lines of 2429, 2430, 2431 from hand_20261107_e3_shire.json and apply again. Visual acceptance: pending.

Capture rooms: 2426, 2428

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Around 2426-2428 the big hobbit hole still stands in a pale yard closed by grey stone walls on its east, and stone wall pieces stand beside the other holes; the north garden is ringed by a hedge. Walls still go round the holes.

Look at: Hobbiton Small Street 2426-2428: the stone wall east of the big hobbit hole's yard and the wall pieces near the holes

Pictures:

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1383 (A stone wall course is laid in front of the hobbit holes on Small Street), and this ticket waits for it.

## Aligned with House kit 2026-12-24

Already in House kit's branch (d45b9791ab, FIX.1383); House kit checks 2426-2428 in the game after the bake.

## Aligned with House kit 2026-12-24

Already in House kit's branch (d45b9791ab, FIX.1383); House kit checks 2426-2428 in the game after the bake.
