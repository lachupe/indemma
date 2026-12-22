---
id: "MAPEDIT.59"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.59"
owner: "unassigned"
closed: "2026-10-29"
---

# MAPEDIT.59 — Layout batch G: the Lhun mouth (MAPEDIT.46): 104357 an island, sea west of 104361/104362

## Closing evidence

Superseded 2026-10-29 by MAPEDIT.46: same title and rooms; the audit lines say "batch of MAPEDIT.46" / "built as MAPEDIT.59; close together". Its look (104357 an island; sea west of 104361-104364) is carried by MAPEDIT.46 on the one Gulf of Lhun look with FIX.298. Triage 2026-10-29 (critic-tickets QH-15a).

## Request

Request: the user, 2026-10-16 (layout batch L18, MAPEDIT.46): "So, this is about room 104364, 104363, 104361 - the need the same gulf treatement, to get rid of the rocky edge to the west. The island is 104357, it needs to actually become an island"
Rooms / stable keys: 104357 An Island in the River (62,-57), 104356, 104359, 104361, 104362, 104363, 104364 River Lhun; 878 A Dwarven Home and 877 on the north bank; the cells (61,-56), (60,-59), (60,-60) hold no room
Expected result: the three cells carved to water by the bake (sea_mask.py rerun after the bake); the room side (104356's west and 104359's north side onto the carved water) is NOT done: the sea hand list would make them rooms of the sea (lighter blue patches in the river), it needs an inland open-water side kind or the user

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: the layout batch (MAPEDIT.53-58), worktree height-step4, one found refresh, one bake, one gate (step4.md)
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/world/bake.json coast.carve: three entries naming a `cell`; tools/world_bake.py carve_coast() takes `cell` entries (a cell no room holds): the one minimal code change of the batch, because the carve was by room only
Undo: drop the three `cell` entries of coast.carve; the carve_coast cell branch is harmless without them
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
Status / next action / blockers: written on height/step4 (layout batch); the bake and the user's eye pending

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

### 2026-10-18 mapedit8
See MAPEDIT.46's 2026-10-18 mapedit8 entry: the room side done with the `open_water` side kind; the carve taken by the mapedit8 bake.

**2026-10-24 audit:** batch of MAPEDIT.46.
