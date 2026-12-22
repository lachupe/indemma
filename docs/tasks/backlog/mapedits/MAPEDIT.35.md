---
id: "MAPEDIT.35"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.35"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.35 — Misty Mountains (NOC pack): the Snowy Peak 8560 and A Mountainside 8559 in the empty cell west of 8501; the gaps round 8762, 8333/8334, the Hut 17788, 8290 and 8289

## Request

Request: the user, 2026-10-16: "8560 and 8559 both this rooms should be placed near this room 8501. Right in the space west of this 8501, there is an empty space, and this is the space for the peak and two squeezed in rooms. This is very similar to rooms up from 8264, they HAVE to be placed to the east of this room, there is space, this is the peak, this is the story." Checked 2026-10-16: no layer on main or on the bake branch (worktree-agent-a912028c11e0dbb07) has a line for any of the three rooms.
Rooms / stable keys: Path among the Mountains 8501 (mume:4577469) at (458,-47,0), up to A Mountainside 8559 (mume:5271142) at (461,-49,0), up to Snowy Peak of the Mountain 8560 (mume:2943712) at (461,-48,0) (MMapper: (462,-47), (462,-46)). The cell west of 8501, (457,-47,0), is empty (2026-10-16 census); around it 8536 west, 8503 north, 8499 south.
Expected result: 8559 and 8560 squeezed together into (457,-47), the peak there: the mountain rises west of 8501 and its way up stays a short climb, not a far way three cells east. Like MAPEDIT.19 C (8264's climb to At the Top 116257, east of 8264), hand positions alone leave the rooms low on the old land: the peak needs a re-read of the relief there and a bake (FEAT.15 (d)); do the two together in one bake.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.


### More of the same pack (the user, 2026-10-16)

Cells as drawn on main 2026-10-16 (tools/arrow_census.gd dump; x east, y north).

B. "8764 and 8762 dont need to stay apart on the map, there is enough place next to 8762, just move the area closer."
   In a Deep Gully 8764 (452,-59) is 8762's `down`; On a Mountainside 8762 (454,-58), up to On Top of a Mountain 8338
   (454,-57), east to A Shallow Cave 8763 (455,-58, cave:mume:6804124). Move 8764's area (8764 with 8765 south of it and
   what hangs on them) next to 8762.
C. "8334 and 8333 have their southern rooms torn away. I think this happened because of the Hut 17788 and its 4 rooms,
   which may all be either instance or miniature directly one west of 8344 and may be 8343." The Trail 8334 (457,-58)
   south to On a Mountainside 8313 (457,-62), drawn as a maze way; On the Mountainside 8333 (456,-58) south to On Top of
   a Mountain 8314 (456,-62), a path: both four cells apart. Inside the Hut 17788 (461,-59), west of End of the Path
   8344 (462,-58; its south Animal Pen 8343 at 462,-59), and the Living Room 17787 (460,-59, enclosed:mume:11187317)
   with 17789 north, 17790 south: the hut's rooms as one miniature (or instance) entered from 8344 (and maybe 8343), so
   the rows they spread over close and 8313/8314 meet 8334/8333.
D. "8347 this room may be connected by an actual tunnel with 8290, which in its turn should be relocated to the south of
   8295, on a sort of ledge below the room." Steep Path 8347 (464,-55) west to Steep Path 8290 (463,-62), an arrow;
   8290 north to Small Crossing 8295 (463,-56), an arrow. 8290 to the cell south of 8295 (463,-57 holds Sharp Bend 8298
   today, itself 8347's `south` by an arrow), lower, a ledge under 8295; 8347 - 8290 drawn as a tunnel.
E. "8289 this room also may be moved north together with the whole zone to the west to close the gaps." Narrow Gap 8289
   (462,-62), east to 8290, west to In a Valley 8288 (461,-62) and on west: with D, the zone west of 8289 north as one.

Order: C (the hut as a miniature frees the rows), then D/E together, then B; A with MAPEDIT.19 C in one bake. Before
the edit, check every way's direction against the room words and count the far ways in the box (448,-66)-(466,-44)
before and after.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: 2026-10-16 (the coordinator), cells only, after MAPEDIT.36's first pass, in
data/overlays/spaces.json (tools/place_by_hand/noc_mapedit35.json, its plan noc_mapedit35_plan.py):
- C and E: the valley zone south of 8333/8334 (34 rooms: 8313, 8314 and all their ways south, east and west to 8287-8290,
  8307-8332, the caves 8323-8329, 8339-8342) three north: 8314 meets 8333, 8313 meets 8334 (a path and a maze before).
  The Hut (enclosed:mume:11187317, 17787-17790) a miniature in the one cell west of End of the Path 8344 (a hand
  footprint), not the six cells its rooms took. Narrow Gap 8289 the south half of the Animal Pen 8343's cell.
- D: Steep Path 8290 a ledge one storey under Sharp Bend 8298, south of Small Crossing 8295, three cells deep to 8289's
  row. 8347 - 8290 drawn as a tunnel: not done (a way's look, its own change).
- B: In a Deep Gully 8764 and its gully (8765, 8766, 8771-8775) one east and one north: 8764 beside 8762.
- A: A Mountainside 8559 and the Snowy Peak 8560 the east and west halves of the empty cell west of 8501.
- MAPEDIT.19 C: the user's layout B: Dangerous Climb 8264 the north half of its cell, 116255 and 116256 its south-west
  and south-east quarters (the way up), At the Top 116257 the cell east of it (446,-51); (447,-51) the far side.
- Census (box 440-470 x -75 to -44): touch 1001 -> 1004, maze 8 -> 6, path 5 -> 3, arrow 16 -> 17 (8289 - 8290, the
  ledge a storey down).
Undo: take the entries whose evidence starts "MAPEDIT.35 (geometry" out of data/overlays/spaces.json, and the hand footprint of enclosed:mume:11187317.
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: the heights (the block's relief re-read and a bake, with MAPEDIT.36); a room in part of a cell stands on its cell's one land in the client (MAPEDIT.19's blocker), so the halves and quarters may stand by storeys until that is fixed.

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

The block re-read and baked (docs/tasks/misty-block-ship/reproduce.sh, deleted: git log --diff-filter=D -- docs/tasks/misty-block-ship/reproduce.sh, scratch storage/scratch-bake/noc-1016; data/world
and the relief layers) on MAPEDIT.36's and this ticket's cells. MAPEDIT.19 C's way up as halves, not quarters (the
quarters' stairs on their shared side stood apart: way_placement_smoke): 8264 the north half of its cell, 116255 its
south half, 116256 the south half of (446,-51), At the Top 116257 its north half. Lost in a Blizzard (patch:mume:778446)
a hand portal on the one cell north of Mountains 8640, as the bake worker's note had it. Status: needs-verification
(the user's look).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
