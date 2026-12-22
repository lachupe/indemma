---
id: "MAPEDIT.2"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.2"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "375-381"
closed: "2026-10-16"
---

# MAPEDIT.2 Rocks along the gulf where the words say deep water and huge waves

## Current triage

Sea rocks/deep-water request is owned by FIX.69(a); retain request and acceptance location, do not create a second implementation task.

Evidence: ["TODO.md:375 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 375–381

- **MAPEDIT.2 Rocks along the gulf where the words say deep water and huge waves** *the user, 2026-10-04, same
  screenshot*: "the walls in the water - they should be replaced by something. There is no exit, but the
  descriptions clearly state that there are no wall, but deep water with huge waves. So we need to replace the rocks
  with that too." The water rooms' exitless west sides are drawn as rock banks. Ticket: FIX.69(a) (the `sea_edge`
  side kind: open water beyond, no wall; deep water and breaking waves where the words say so). Owner: Map Analysis
  (the FIX.69(a) + FIX.73 package).

## Handoff

### 2026-10-15 sea-mapedits (batch sea-mapedits: MAPEDIT.2, 5, 6, 3; FIX.112, FIX.69, FIX.113)

State: needs-verification. Branch: worktree-agent-ac3229b7ae080eb6c (worktree .claude/worktrees/agent-ac3229b7ae080eb6c); pictures off screen
(xvfb, the shipped layers, noon), Forward+ `-after.png` and, for the shader, Compatibility `-after-compat.png`, in
/home/aza/mume/captures-2026-10-15/sea/. No found.json refresh is needed (nothing of the layout or the layers changed).
Seen: the gulf's rooms of the sea (The Gulf of Lhun 104383-104392, the south-west gulf 110690-110704) have no rock,
hedge or bank on their sides onto the open sea (MAPEDIT.5's hand list, on main since 2026-10-08), before and after
(MAPEDIT2-104386-wide-before.png / -after.png). What was still wrong is the user's "the whole west edge should already
be open sea": the rooms' water was a darker, streaked river water ending on the cell's line against the world's sea.
Changed (FIX.112, option a): a room of the sea is drawn with the world's sea's colour, mottle and grain, so the gulf is
one water (MAPEDIT2-104386-wide-after.png, MAPEDIT5-104386-west-after.png, both renderers).
Not done: "deep water with huge waves" as waves (the world's sea has none; one sea was the record's choice).
For the user's eye: stand in The Gulf of Lhun (104386), look west and pull back; pass = no rock or wall in the water,
the rooms' water and the sea beyond one water with no line. Undo: revert the batch commit (the FIX.112 hunks).
Question (in FIX.69 too): River Lhun 104393 and 104394, just north of the user's list, still have a rocky bank on their
west side against the world's sea (FIX112-104376-mouth-after.png, top left): extend the hand list to them?

### 2026-10-15 sea-mapedits, round 2 (branch sea2: the user's answers 17 and 18)

The user, 2026-10-15 (answer 18): "yes, add River Lhun 104393 and 104394 to the sea list" (their west sides open sea, no rocky bank). Done: data/overlays/sea_sides_hand.json gives 104393 and 104394 open_sea on their west side (`sides` west),
and data/overlays/readings_sides.json takes those two rooms' entries from tools/readings_sides.py (only them merged in:
a full rerun of the tool tonight also rewrites some 30 unrelated rock and cliff sides from the current bake, which is
not this batch's). They are drawn as the sea too (MapTerrain.sea_look(), a hand sea edge). Pictures off screen (xvfb, Forward+, shipped layers, noon) in /home/aza/mume/captures-2026-10-15/sea/.
MAPEDIT2-104393-mouth-before.png against -after.png (from 104376 looking north), MAPEDIT2-104393-west-after.png: the
rocky bank is gone, the water runs on into the world's sea. Seen in the last: north of 104394 and west of 104370 a
pocket of the world's water keeps rocky banks on the cells' lines (their sides were not in the answer; a question if
the user wants them open). Status stays needs-verification. Undo: drop the two rooms from sea_sides_hand.json and
their two entries from readings_sides.json.

### 2026-10-16 mapedits-1016 (the user: "All three"; the pocket's sides and the waves)

State: needs-verification. Branch claude/mapedits-1016-gulf-tharbad (worktree <mume>/mume3d-mapedits-1016), with the batch FIX.227, MAPEDIT.6, 38, 39, 40; shared handoff <the edit machine's session notes>/mapedits-1016-handoff-2026-10-16.md.
The pocket of the world's water in the cell 61,-63 seen on 2026-10-15 (north of 104394, west of 104370) is now open
water on all three of its rooms' sides: data/overlays/sea_sides_hand.json gives River Lhun 104394 `sides` west and
north, 104370 west, 104364 south (open_sea), and data/overlays/readings_sides.json has their sea_edge entries in the
tool's form (written by hand: tools/readings_sides.py's full run here wrote only 31 rooms, its land input not
resolving in this worktree; the next full run of the tool gives the same entries from the hand list). Undo: drop the
three rooms' additions from sea_sides_hand.json and their entries (104394's north) from readings_sides.json.
The sea's waves: TODO 5.13's first part (its handoff). Checked: tests/gulf_tharbad_mapedits_smoke.gd (the four
sides). Not seen.


### 2026-10-16 gulf-sea-waves (branch claude/gulf-sea-waves, with FEAT.54): the mouth's west bank, the island

The user, 2026-10-16 (through the coordinator, from River Lhun 104364 looking south-west, storage/captures/
lhun-mouth-104364-20261016.webp): "I also filed a request to open up the rooms like this 104364 and some to the north
... can you fix this and also fix the sea to match with this opening?", then: "So, this is about room 104364, 104363,
104361 - the need the same gulf treatement, to get rid of the rocky edge to the west. The island is 104357, it needs to
actually become an island".
Done: data/overlays/sea_sides_hand.json gives River Lhun 104361, 104362, 104363 `sides` west and 104364 west (with its
south) open_sea; 104362, between 104361 and 104363 on the same bank, is with them so the open side runs unbroken (drop
it if the user wants only the three named). data/overlays/readings_sides.json takes the tool's entries for those rooms
only (tools/readings_sides.py run into a scratch file; its full run here writes 32 rooms). They are rooms of the sea now
(MapTerrain.sea_look()): FEAT.54's lighter, calm room sea. Checked: tests/sea_colour_smoke.gd (the four rooms' sides,
sea_look), tests/test_readings_sides.py (sea_edge 74). No found.json refresh (no layout change).
Not done, needs the land bake (the other machine's; nothing here touches it):
- West of 104361 and 104362 the world is land (classes.bin water 0 in the cells 60,-59 and 60,-60, heights -0.6 and
  -1.4, drawn as sand); west of 104363 and 104364 it is already the world's water. For the sea to meet the opened bank
  there, those cells need carving to water (bake.json `carve`, after which the rebake).
- 104357 "An Island in the River": all four rooms beside it are water, but the cell north-west of it, 61,-56, holds no
  room and the world is land there (classes 0, height -0.6), so the north bank (878, 877) reaches the island's corner
  through it and through the banks that 104356 (its west side) and 104359 (its north side) draw against that empty cell.
  The words say water flows there ("Northwest of this island the river flows over an impassible mud bank", 104356: "To
  your west, a portion of the current flows over an impassible, shallow mud flat"). To make it an island: the bake
  carves 61,-56 to water, and those two sides open onto it. Opening them by the sea hand list would make 104356 and
  104359 rooms of the sea (blue patches in the river), so it waits for an inland open-water side kind or the user's say.

### 2026-10-16 REQUEST to the land-bake owner (the other machine's agent; from gulf-sea-waves, the coordinator's word)

**For the land-bake owner:** please do these in the bake (data/world/bake.json and the rebake). Nothing on this side
touches heights, classes or bake inputs.
1. Carve the cell 61,-56 to water (today land, classes.bin water 0, height -0.6). It holds no room. It sits between the north
   bank (878 A Dwarven Home, 877 Outside a Dwarven Home) and An Island in the River 104357's north-west corner, and its
   land is what joins the island to the bank. The words: 104357 "Northwest of this island the river flows over an
   impassible mud bank"; 104356 "To your west, a portion of the current flows over an impassible, shallow mud flat".
   The user: "The island is 104357, it needs to actually become an island".
2. Turn the sand at the cells 60,-59 and 60,-60 into the sea (today land, height -0.6 and -1.4, drawn as sand), west of
   River Lhun 104361 and 104362. Their west sides now open on the sea (this branch), but only west of 104363 and 104364
   is the world already water. The user: "fix the sea to match with this opening".
3. After the rebake, rerun `python3 tools/sea_mask.py` (FEAT.54: the sea apart from the lakes, derived from classes.bin;
   sea_colour_smoke fails while it is stale), and tell the coordinator.
Then, on the room side (any worker, after 1): open 104356's west side and 104359's north side onto the carved water.
The sea hand list would make those two river rooms rooms of the sea; use an inland open-water side kind if there is one
by then, or ask the user.

### 2026-10-16 closed (the user: "Mapedit 2 sounds ancient. CLose it? Is it done?")

Done. Its own work has landed: the gulf's rooms and the river mouth's west bank (104361-104364) open on the sea with no
rocky edge, and the sea's look is FEAT.54's. What is left lives in the bake and moved to MAPEDIT.46, for the land-bake
owner: 104357 becomes an island, the sand west of 104361/104362 becomes sea, sea_mask.py is rerun, and then 104356 W
and 104359 N are opened. The REQUEST above is carried over there in full. The look stays in docs/revision.md's rows.
