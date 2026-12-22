---
id: "MAPEDIT.36"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.36"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.36 — Misty Mountains (NOC): the big shift two north from 8237-8239 and the line of 8258, east and south of it

## Request

Request: the user, 2026-10-16 (more important than MAPEDIT.35, the same NOC pack): "starting here 8462, this room needs
to either squeeze in northern or go BELOW and be sort of room under rock above it. Open, but there needs to be a room
above. Now the big changes: 8239, 8238 and 8237 need to move 2 rooms to the north and a bit up. storey, half a storey,
a bit. This will lead to the whole terrain north, down and east of this swift to move as well." Hints: "8485 needs to be
squeezed north. 8478 and 8479 squeeze together and move up and west from 8477, where they belong. 8490 moves right
BELOW 8492 with the secret cave to the north as it is, as instance. 8482 and 8483 share a room where 8482 is at the
moment. 8486 is moved one north and also squeezed with the lake 8487. The lake 8487, 8488, 8489 all move 1n and/or get
squeezed in their rooms to the north. THere is enough space to the north of 8488 at least, this can represent the
lake. All rooms in the line 8258 and literally all room east of it and south of it move north. where needed and possible
rooms that are there to the north at the moment, need to get squeezed, get UNDER the rooms upwards. Where needed with
negative climb cliff. ... When this move happens. For example 8234 and 8215 end up next to each other, like west east
next. This is also where the gigantic move 'north two steps' should stop. room down does not move. Further hints (hints
should be done before moving bulk of rooms 2n) 8463 needs to be squeezed in southern room or raised above the northern
rooms. 111100 as instance joins the western room, (entrance should be in the western room). Now where the move should
stop. Depending on the layout, but 8300 should not move. 8413 is also the last piece that can move and 8416 is part of
the low land geometry to the east. I think this whole area is critical to get right. Can you analyze desired changes,
and get them done first at least geometrically and later we fix geometries together? Just move bulks somehow, I will
give advices"
Rooms / stable keys: 151 rooms, listed with their before and after in tools/place_by_hand/noc_shift_mapedit36.json.
Expected result: first the geometry (cells), then the heights and the land with the user's advice.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: first pass, 2026-10-16 (the coordinator), cells only, in data/overlays/spaces.json:
- The moving set: everything reached by the ways from 8258, 8237, 8238 and 8239 on their row (y -54 on MMapper's grid) or
  south of it, in the box x 446-470, y -75 to -54, stopping at Mountain Peak 8215, Road through the Lower Pass 8300 and
  Mountain Ridge 8416 (tools/place_by_hand/noc_shift_mapedit36_flood.py): 125 rooms, x 447-466, y -54 to -69, all two north.
  Its edges are the user's: 8234 now beside 8215 (west), 8239 beside its way down 8206, 8298's down to 8300 now three apart.
- The hints, before the shift (tools/place_by_hand/noc_shift_mapedit36_plan.py, its table O):
  8462 squeezed into the south half of 8459's cell (the north half 8459); 8490 a storey under 8492 at (450,-51), 8491
  the secret cave north of it as it was; the lake 8489, 8488, 8487 one north, in the north halves of (450..452,-52),
  the line of 8258 (8258, 8259, 8260) under them in the south halves; 8486 one north to (452,-51); 8482 and 8483 halves
  of 8482's cell; 8484/8485, 8470/8471, 8469/8468 halves of (453..455,-52); 8478 and 8479 halves of (456,-51), west of
  8477; 8463 the north half over both its south rooms 8466 and 8464 (two cells wide); A Crude Camp 8236 and 8216
  halves of (448,-53); the Broken Trail (8441, 8440, 8437, 8436, 8350) one north, squeezed under 8442 and 8438
  where they stand, so that the cell west of At the Wolf Gate 8345 stays free for Goblin-town's model (pandora noc); at the east end 8414 and 8415 one north only,
  8413 the south half of 8416's cell (8416 the north half).
- Census (tools/arrow_census.gd, box 440-470 x -75 to -44; storage/noc-shift/census_main.json, census_after2.json):
  touch 1000 -> 1001, crossing 27 -> 25, path 8 -> 5, arrow 12 -> 16. New arrows: the lake 8489 to 8490 (8490 now
  under the trail) and 8309 - 8415 (a path before; 8415 moved one north, 8309 two).
Undo: take the entries whose evidence starts "MAPEDIT.36 first pass" out of data/overlays/spaces.json (their `was` values are the before).
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: not done in the first pass: 111100 as an instance entered from 8464 (a change of
cave:mume:2547805; it keeps a half cell for now); 8478/8479 "up" and 8237-8239 "a bit up" (heights, the relief
re-read and a bake); MAPEDIT.35's items B-E, inside the moved block, to do on the new cells; the land under the moved
rooms is the old bake's until the re-read and bake.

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

### 2026-10-16 the coordinator: baked

Baked with MAPEDIT.35 (see there). 8237-8239 and 8478/8479 "a bit up": whatever the re-read gives them; the user's
look decides. Status: needs-verification.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
