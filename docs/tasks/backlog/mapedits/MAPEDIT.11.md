---
id: "MAPEDIT.11"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.11"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "517-544"
closed: "2026-11-02"
---

# MAPEDIT.11 The "looserocks" door between The Redhorn Pass (15257) and Mountain Trail (15279) drawn as a black cave arch

## Current triage

Loose-rock door heap implemented; high rock walls north/west still need land changes and crevice conflict resolution.

Evidence: ["TODO.md:517 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 517–544

- **MAPEDIT.11 The "looserocks" door between The Redhorn Pass (15257) and Mountain Trail (15279) drawn as a black cave
  arch** *the user, 2026-10-05, screenshots from both sides*: seen from 15257 (looking north) and from Mountain Trail
  (#15279, mume 16490480, 377,-150; exits [East] by "door", [South] by "looserocks"), the way is a pitch-black round
  hole under a floating stone slab, like a tunnel mouth, between square rock blocks. The words name loose rocks (15279:
  "Many rocks, obviously fallen from the higher mountains, are scattered about and around the small trail here ...
  rock walls rising high to the west and north. To the east you notice a sheer rock face"), and the door is hidden from
  15257 (Flags: hidden:n). Wanted: a heap of loose fallen rocks closing the trail (a rockfall that can be moved), not a
  cave mouth; the trail narrow between rock walls west and north, the sheer face east. Owner: Map Analysis (FIX.65 door
  looks by the words) with Map soil for the walls. Open questions: how a hidden outdoor door should look before it is
  found (Discovery mode hides undiscovered things).

  **2026-10-07, the outdoor doors (docs/outdoor-doors.md):** the door is the rock family's from both rooms, read
  headless from the built rooms: the side a bank of rock, a rolled boulder (`DoorLeaf`, "rock") between two shoulder
  stones, no arch and no cave mouth. An unfound secret builds nothing with Discovery mode on (the rule, as
  outdoor_doors_smoke checks it on synthetic rooms; not checked on this door). Not seen on a screen. Still open: a heap of several loose rocks rather than one boulder, and Map soil's walls.

  Triage FIX.83 (Map soil, 2026-10-05) in docs/history/todo-done-2026-10.md.
  **Looked at and fixed, 2026-10-08 (captures-2026-10-08/mountains/mapedit11-*-before/-after.png).** On main the door is no black arch: a
  boulder between two shoulder stones on both sides (the black hole at the pictures' right is the cave's own mouth,
  cave:mume:16490480 east of 15279, which is right). Done: a door named for several rocks (looserocks, rubble,
  boulders, rockslide ...: RoomDoors.heap_named()) is a heap: six smaller stones lie against the boulder and roll
  aside with it (heap_stones(); redhorn_pass_smoke); and 15279's west side, towards the fall, is a bank of rock now
  as its north side is (it was bare). Tried and taken out again: `side_kinds` crag, high, on 15279's west and north:
  it drew a thin scatter of small stones, less of a wall than the rock band. Still wrong: "rock walls rising high to
  the west and north" is a row of boulders a man high before an open slope: the land must rise there (the bake's
  `walls`, MAPEDIT.8 b). And west of 15279 lies the fall "Bottom of a Crevice", which the words of 15251 put DOWN a
  steep crevice: a wall and a crevice's bottom in one cell (U). Seen from 15279 the door stands on a rise 3 to 6
  over the trail (the two floors are 4.6 apart), dark against the sky.

## Handoff

### 2026-10-15 night-mapedits (batch night/mapedits: MAPEDIT.29, 23, 7, 18, 11, 6, 13, 19, 10)

Status then: open. Skipped in this batch (needs a bake / a decision): the loose-rock heap door is built (RoomDoors.heap_named(),
redhorn_pass_smoke, which ran in this batch's gate) and 15279's west side is a bank of rock. What remains is land, not an
overlay line: "rock walls rising high to the west and north" of Mountain Trail (15279) want the land itself raised there
(the bake's walls, MAPEDIT.8 b), and the cell west of 15279 holds both that wall and the fall Bottom of a Crevice
(15252), which 15251's words put DOWN a crevice: the user must say which the cell is before the bake. `side_kinds`
crag/high on 15279 was tried 2026-10-08 and drew less than the rock band, so no side entry helps.

### 2026-10-15 bake-mapedits (batch bake-mapedits: MAPEDIT.8, 9, 10, 11, 19, 23, 27, with MAPEDIT.16/18's land parts and LEGACY-the-redhorn-pass-and-the-great-gates; branch worktree-agent-a912028c11e0dbb07)

The one combined land bake (tools/world_bake.py into data/world, the user's approval of 2026-10-15), then tools/found_refresh.sh (found.json byte for byte as it was: nothing to refresh). Bake log, movers and scratch bakes: /home/aza/mume/storage/scratch-bake/bake-mapedits-2026-10-15/ (movers-tickets.txt: the rooms these inputs move; movers-drift.txt: what main's unbaked found footprints since 2026-10-11 move). Pictures (off-screen, xvfb-run, Forward+, shipped layers): /home/aza/mume/captures-2026-10-15/bake/<view>-before.png / -after.png.

Status then: needs-verification. The crevice conflict reconciled (adviser consulted, not a user question by the record's
triage): the cell west of Mountain Trail is the wall the trail's words give ("rock walls rising high to the west and
north"); the fall Bottom of a Crevice (15252, a deathtrap, never drawn: "Buried under a small mountain of boulders")
is read as a crack in that wall. Built: raises 15279 west 12 and north 12 (reach 2.5), 15254 north 8, the two over the
fall's cell by a new `through` list (raise_land() may cover a listed room's cell; its lip does not wander off it).
Two client changes so the wall is drawn: LayoutLand.settled_heights() no longer stamps a fall's cell at its floor (the
cell's land is the bake's), and MapLayout.settle_surface() no longer gives a fall the level of the room it is fallen
into from (its floor is its cell's land), so 15254's ground meets the wall (redhorn_pass_smoke: 1.3 apart, it read 4.7
and 5.0 without). Map-wide this touches the 70 falls only, whose cells the bake lays at that same level elsewhere.
For the user's eye: MAPEDIT.11-15279-play, -eyes-west, -eyes-north, -looking-east, MAPEDIT.11-15252-crevice-from-15251
(before/after): high walls west and north of the trail, the loose-rock door between them. Undo: the 15279 west and
15254 north raise lines out of bake.json, the two `deathtrap` lines in src/map/layout_land.gd and
src/shared/map/map_layout.gd back, bake again.

**2026-10-24 audit:** folds into FEAT.91 packages 9 and 18.

**2026-10-25, FEAT.91 package 18 (branch feat91/18-openings, not landed):** the hidden looserocks door (15257 north, 15279 south;
HIDDEN from 15257) is built by rule as cover: no boulder leaf, no heap stones rolling, no frame; a dark lumpy gap across the line
between two big rocks either side, loose rocks heaped before it on both faces (BarrierOpening.build_hidden(), cover_of() "rocks").
Count first: 220 hidden natural doors on the map, 9 of them loose rocks (heap_named()), 6 a lichen curtain; the rule covers those
15. redhorn_pass_smoke's heap check is now that rule (no boulder leaf, a gap, four rocks or more). Before/after:
storage/tmp/feat91-18/pairs/looserocks-15279s.jpg. The land's walls (package 9) are not touched.

**2026-10-25, package 18 round 2 (the user: "Why did we change a loose-rock door to dark portal patch?"):** the dark gap is gone.
The hidden looserocks door reads as the rock barrier round it until it opens: a screen of the barrier's own rocks across the gap,
two halves that part as leaves when the door opens (BarrierOpening.hang_rock_screen()); every hidden rock door (30) alike.
redhorn_pass_smoke holds it (two halves, no heap stones, on the ground). Eye-level before/after:
storage/tmp/feat91-18/r2/pairs/looserocks-15279s.jpg.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
