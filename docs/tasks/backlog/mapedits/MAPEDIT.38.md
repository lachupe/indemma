---
id: "MAPEDIT.38"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.38"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.38 — A Shack (108324): smaller, on the west side of its cell or squeezed into the room west of it

## Request

Request: the user, 2026-10-16, with a screenshot of A Shack (108324) drawn as a whole open grass cell with a small boat in it: "I guess this room 108324 could be smaller, taking just the west side of the room, or even squeezed into the western room."
Rooms / stable keys: A Shack #108324 (its one exit: west) and the room west of it (on adra.xml: A Shack 108324 FIELD 62,-80, west to 1370). Its words: a rickety small building, roof with holes, planks and sawdust, a small boat taking form in the centre.
Expected result: the shack drawn as a small rickety boat-building shed on the west side of its cell next to its west neighbour, or as a small space inside the west room's cell; the rest of the cell free; its door on the west.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: FIX.227, MAPEDIT.6, MAPEDIT.38, MAPEDIT.39, MAPEDIT.40; owner mapedits-1016 (this branch); shared handoff /home/db/.config/Claude/side-session-notes/local_c4a5e84c-09bb-4ee5-9e9b-8673c05f7e45/mapedits-1016-handoff-2026-10-16.md
Map identity: /home/db/mume/adra.xml; A Shack 108324 = mume:14764235 (FIELD 62,-80), Sandy Beach 1370 = mume:3648469
Authoring frame / displayed frame: the world's frame for both
Edit / owned layer entries: data/overlays/spaces.json rooms.mume:14764235 position+size (tools/place_by_hand/mapedit38_shack.json): the whole cell 62,-80 -> the west half (middle 61.75,-80, size 0.5x1), against Sandy Beach; data/overlays/readings.json rooms.mume:14764235 `sky: roofed` (curated hand entry, its words: "This small building is quite rickety and the roof contains numerous holes"), so it is drawn as a small roofed building with its way west through its wall instead of an open grass cell. Its props stay the readings' (lumber; the boat-in-the-making is not a separate prop).
Undo: take out the lines tagged `(tools/place_by_hand.py, mapedit38-shack)` from spaces.json (or revert this ticket's hunk) and delete tools/place_by_hand/mapedit38_shack.json; delete the readings.json entry mume:14764235
Undo restores: no hand line for 108324 (MMapper's whole cell 62,-80, the room's own FIELD sky: open)
Dependencies / unresolved choices: found.json: the stated sky makes the found layer stale ("layers changed ... sky") until the designated writer's refresh

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: met headless: 108324 at 61.75,-80 size 0.5x1, its way west meets Sandy Beach; MapBuildings makes it a building (roofed); the cell's east half is free
Focused checks / batch quick gate: tests/gulf_tharbad_mapedits_smoke.gd (new, all five requests) and the batch's one tools/quick_gate.sh with havens_block_smoke, props_smoke, room_sky_smoke, local_spaces_smoke: see the shared handoff for the verdict and log
Found refresh: pending: the designated writer's tools/found_refresh.sh after landing (the stated sky is a found input)
Visual acceptance: not inspected (no capture asked); the user's look from Sandy Beach 1370 (docs/revision.md)
Branch / SHA / dirty paths: claude/mapedits-1016-gulf-tharbad (worktree /home/db/mume/mume3d-mapedits-1016)
Status / next action / blockers: needs-verification: the user's look; then done

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

### 2026-10-18 mapedit8
The user, 2026-10-18: "geometry is ok, but why is there a wall like that?" Done: A Shack 108324's hand reading (data/overlays/readings.json,
mume:14764235) gets materials walls timber, floor planks, state ruined ("quite rickety ... Many wooden planks"). No holed-roof mechanism
exists in code (roofs have no holes), so the roof stays whole. Which room drew the grey stone panels: see the batch report (capture).
Undo: drop the `materials` field.
Capture (off screen, storage/height-field/mapedit8/captures/shack-108324.png, after the bake): the two panels are the shack's own walls (its closed sides in the west half of its cell), now timber, not 108323's ruin. The roof has no holes (no such mechanism).

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
