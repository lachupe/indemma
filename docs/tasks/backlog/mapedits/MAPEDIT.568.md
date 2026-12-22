---
id: "MAPEDIT.568"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
superseded_by: "MAPEDIT.1460"
closed: "2026-12-21"
---

# MAPEDIT.568 — Lhun-mouth piers out of the elf-village miniature, over the water

## Request

Request: The user, 2026-11-12 (via New Coordinator): "It seems the layout should be slightly different. The pier is above 110704. It should be taken out of the miniature, it seems, and placed out there in the world, likely together with 110637 (east of the pier, above water as well?)"; the proposal answered "Yes, do it".
Rooms / stable keys: 110637 Broad Pier, 110713 Narrow Pier (in space:cobblestone-street, the elf-village miniature at 52,-88); 110714 River Mouth (52,-87), 110704 Shallow Shoreline (51,-87); 110562 Cobblestone Street.
Expected result: both piers leave the miniature and stand in the world over the water their ways reach (Broad Pier over River Mouth, Narrow Pier over Shallow Shoreline, as the Narrow Stone Bridge 110559 stands over its river, FIX.63); the village keeps its six rooms; every exit unchanged.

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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already held: the piers 110637 and 110713 stand out of the village miniature over the water (spec tools/place_by_hand/lhun_village_bridge.json). No edit. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> make the pier smaller, make it take like 0.5 southern part of the room

Capture rooms: 110704, 110637, 110713

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: lhun_village_bridge.json; BUT stage_note: acceptance 2026-11-20: broken, see the record
- the branch field was: mapedit/pack-1119

## Superseded 2026-12-21 by MAPEDIT.1460

The Narrow Pier 110713. Audit 2026-12-21, reviewed by Fable.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1353 (A dry room over a water room in the same cell counts as two rooms in one cell), and this ticket waits for it.
