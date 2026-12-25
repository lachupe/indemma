---
id: "MAPEDIT.320"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 9730c1154dd75e52 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.320 — Door of 16444 A Pool beneath the Waterfall stands far under its water: read the room text first

## Request

Request: The door of 16444 is a crack beside a waterfall pool and stands up to 4 units under the pool's water. Read the room text FIRST: some MUME doors really are under water and lead to an air-bubble room, so a door below its water can be right. The bank check (water_verdict R1/R2) no longer counts door thresholds, so this is not a check debt; it is what is seen.
Rooms / stable keys: 16444 A Pool beneath the Waterfall (and 16426 At the Top of a Waterfall)
Expected result: The door reads as an opening onto the pool at the right height, or stays under water if the text says it is.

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

Outcome 2026-11-07 (batch e4-redhorn, branch mapedit/1107-e4-redhorn): the door west of A Pool beneath the Waterfall 16444 into the cave behind the waterfall (space:in-a-cave-behind-the-waterfall, way 16444 west) stands at the room's floor, which for the pool is its water surface, not on the pool bed (portal field stands: room, spec hand-20261107-e4-redhorn). The door node did NOT change in the trial: the space's portal node (transform y 40.0469, placed level 0, low -1.7969) is identical before and after; only its meta origin reads hand. `stands: room` acts only in a bake (tools/world_bake.py lays a space at its front portal's outside room's floor; LayoutPlacement floor_by), and the trial does not bake. Unproven until the integrator's bake: the bake must show the door at 16444's water surface (not the pool bed, up to 4 under it). Undo: drop the key from the entry space:in-a-cave-behind-the-waterfall in that spec. Visual acceptance: pending.

Capture rooms: 16444

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_e4_redhorn.json

## Map-edit package 2026-12-21

One part belongs to FIX.379; see its note of 2026-12-21.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
