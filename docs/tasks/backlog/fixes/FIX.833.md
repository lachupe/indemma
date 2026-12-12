---
id: "FIX.833"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "6062bac68dcc 2026-12-04"
stage: "fixing"
branch: "fix/exit-census-833c"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.833 — Every exit of the map is one way record naming its far room (649 exits with none of their own)
## Goal and scope

Every exit of the map (MMapper's `<exit>` with a destination) is exactly one way record of the edge table that names its far room, so
the side stage never lays a wall, cliff or void over a real exit and the game knows where every way leads. Measured by Fable's night plan
(2026-12-03, `<storage>/fable-1203-night/PLAN.md` E1; the list `<storage>/fable-1203-night/exits_lost.json`) against data/world/edges.json.gz
of package w6: of 85,847 exits, 649 (425 rooms) have no way record of their own:

| Exits | What the table holds | What the player gets |
|---|---|---|
| 386 | a one-face edge `kind: void`, `kind_by: "no destination"`, though the exit HAS a destination (66 back into their own room, 76 to the room straight across, 244 to a room not across) | nothing says where it leads; the row is `open` |
| 196 | the face holds ANOTHER exit's edge; this exit is not flagged on it. 20 sit on a `closed` edge: a wall or cliff over a real exit (610 W, 629 N, 7049 E, 7063 N, 11701 E, 5801 S ...), 26 on a Portal's model, 22 on an opening | the side is drawn for the other way |
| 67 | a way up or down paired with a room that is not its destination | the end record exists, the edge's far room is wrong |
| 97 | an UNMAPPED exit not flagged on any record | no "leads somewhere unknown" anywhere |
| 27 | direction `unknown` | no record, no report |
| 47 | exits with 2-3 destinations | one recorded, the rest dropped silently |

Rooms: mostly forests and mazes (Old Forest 3179-3290, 17317-17540, Lorien 7049-7063, 98507-98536).

Owned paths: src/shared/rooms/edge_ways.gd (`_faces()`, `record()`, `_make_closed()`, `_single()`), src/shared/rooms/edge_table.gd
`problems()` (T10), src/shared/rooms/way_sides.gd `row()` (reads `far`), bake/steps/bake_edges.gd, the side stage's closing rule, the side census.

Fact and owner: new: `exit.record` ("every exit of the map is exactly one way record naming its far room"), owner
`src/shared/rooms/edge_ways.gd:sides` (stage 4, bake_edges.gd writes it).

## Acceptance

- `EdgeTable.problems()` (T10) holds three rules any map satisfies: (1) every exit of the catalogue with EXIT set is flagged on exactly one
  record that names `far` in its `outgoing`; (2) no record is CLOSED on a face that has a flagged exit in any record; (3) VOID only with an
  empty `outgoing` (unmapped).
- A bent exit (its far room's opposite face taken, or not its mirror) gets its OWN one-face record `{a, dir_a, exit_a: true, far, bent: true}`
  with the kind its face decides (open / opening / drawn), never VOID and never CLOSED. A self loop: `far == a`, kind `open`, `loop: true`.
  Extra destinations in `also: [ids]`. `unknown`-direction exits listed in the bake report (`counts.unplaced`), not drawn.
- The side stage closes a side only where NO record on it has an exit; the side census fails on any closing piece spanning the window of a
  face with a flagged exit.
- Writers deleted: `_single(.., led=true)` as the catch-all (only the unmapped case stays); the "first kept wins" overwrite in `record()` for
  faces of different exits; `WaySides.row()` reading a void as `open` with no far room.

## Validation

A fixture map of four rooms (a bent one-way, a self loop, an unmapped exit, a two-destination exit): each exit has a window or a reported
reason; the T10 rules on the real map's edge table; the side census; quick_gate. Needs a package bake.

## Decisions and evidence

- Fable, 2026-12-03 (night plan E1, routed by the coordinator; the user: "fable is decider for complicated things ... Improve exits
  handling"): the decision above. The record is per EXIT FACE, not per pair: an edge whose two exits mirror each other stays one record
  (99.2 % of exits today). VOID keeps one meaning: `to` is empty (UNMAPPED), `unmapped: true`.
- Root cause: `edge_ways.gd` `_faces()` builds an exit's edge as [room, dir, far, opposite(dir)] from `RoomWays.far_end()`, assuming the far
  room's opposite face is free and the exit is its mirror; `record()` keeps ONE edge per face, first come first kept (`_records[face]`), so
  where the far room's opposite side has its own way (mazes, forests, bent one-ways: 603 S -> 602 whose N leads to 605) the second exit
  loses: `_make_closed()` finds the face "not its own" and files it as `_single()` = VOID "no destination", or it stays silently on the other
  edge. `far == id` returns [] and becomes VOID too. T10 checks every SIDE is a face of some edge, never every EXIT.
- Fable's amendment (2026-12-03, "Night decisions", call A, the wall-over-way question): a bent exit opens its side only where no other
  room's closed face lies on that line; otherwise the wall wins and the exit is the marker: its drawn result is a reported reason
  `over_wall: <wall key>`, the arrow naming the far room, no opening, no leaf. The 88 such walls are layout faults (their own ticket).
- Not covered elsewhere: FIX.794 covers the leaf and cover of rows that exist; FIX.793 S3 the stretch owner. Caves reads `far` in WayObject.
- Price (Fable): 6 h (rule + T10 + fixture 3 h, side stage and row 2 h, census 1 h).
- Cities, 2026-12-04 (hole 2c): (1) ONE corridor source: the side stage writes every corridor it cleared and T3 held beside side_pieces.bin,
  in a bake-only sidecar side_ways.json.gz (`ways`: [key, frame, storey, deck, cx, cy, ax, ay, hw, hl, h, lets], `lets` the keys T3 lets stand
  in it; `decks` the keys laid off deck 0; the coordinator: not in the header, which the game parses at every start; manifest ("world", False)); the census asks T3's own test (side_checks.corridor_hits()) on exactly those, never a corridor of its own; FILE_SLACK deleted (the
  only allowance left is what the record's rounding can move, 0.006 of reach, 0.005 of height, which provably never fails a piece T3 passed).
  (2) Fable's call A widened: a bent way that lays nothing of its own yields to another room's drawn face on its line, a closed face with no
  exit or a way the stage frames there (its way run); the other face wins and the bent way is its `over_wall` marker. The owner rule covers
  757 east (the miniature 17538's west way owns the line). One rule, side_pieces.prepare() with side_stretches.wall_over(); no key named.
  (3) A void face with an exit (`unmapped`) is a way of its face at its WaySides window (side_compose.void_way(), asked by compose() and the
  stage alike; side_frames' one_way() and its relay deleted): never the face's closure run whole over it, never the whole side given up.

## Handoff / resume

Updated: 2026-12-03 (Cities, fix/exit-record-833)
Commit: fix/exit-record-833 (on fix/way-object2-794 and fix/walls-s4-793)
Implemented: EdgeWays._faces()/_pairs(): an exit pairs with its far room's face only where that face leads back (a mirror) or has no exit of
its own and no other room's way holds it (the first drawn beside it whose way leads in); else its own one-face record (`far`, `bent`), a
loop its own (`loop`, open), further rooms in `also`, a void only `unmapped`. EdgeTable.exit_problems() (T10): the three rules, on the edge
bake (bake_edges.gd passes the catalogue). WaySides faces carry `far`. Side stage: a bent way whose line another room's closed face with no
exit stands on (on its storey) lays nothing, held `over_wall` (call A); a hand-closed face under a one-way stands (call D, 1199 N); the header
lists `over_wall` {way: wall}. Fact exit.record.
Validation: edge kinds smoke (69 checks: a bent way, a loop, a way to two rooms and its way back, two ways up into one room, a way to
nowhere), way_object smoke (142: a one-face row, the marker); the edge bake on the real map passes T10's exit rules (0 problems; the first
trial had 46, main's table 649): 865 bent records, 92 loops, 45 with `also`, 288 unmapped; the side stage on it: T0-T10 0, frames 0; hand
lines 80 taken, 7 moved, 2 not (1619 E: no rock kind fits its band; 12379 N: a one-way from 119686 in a local frame into a land room's
hand-closed face: the edge is laid in the frame, where the land room is not; reported, a frame-and-land split rule is a follow-up).
Next action: gate and hand over (with fix/way-object2-794 and fix/walls-s4-793 under it).
Blockers / unverified: not yet: `unknown`-direction exits in the bake report (counts.unplaced, 27); the side census check of a closing piece
spanning a flagged exit's window (T3 holds it for the ways the stage frames).

Slice hole 1 (Cities, 2026-12-03, fix/exit-record-833b; Fable's review, "record() still repairs by asking order"): EdgeWays._claimer() is
the one rule for a face whose room has no way back through it (a room beside it leading in, else the lowest id, as a number, of the rooms
leading in: _leaders(), one index a stamp); _pairs() and _faces() ask it alike. record()'s repair and _compute()'s own_face path are
deleted; a face decided twice is a clash line T10 stops the edge bake on. Test: faces asked forward and backward give the same records
(edge_kinds_smoke). Real-map edge bake: 75,378 records, identical to the branch's before, T10 0. Hole 2 (the drawn check: no closing
piece across a way's window, read on side_pieces.bin's header `entrances` and the pieces) is next, with the after-bake tests.

Slice hole 2 (2026-12-04, fix/exit-census-833c): the drawn check is ONE rule, tools/place_walls_census.py across_ways() (a closing piece,
not a way's own furniture, inside a way's window on its walk), asked by exit_windows() over every side of the map with a flagged exit
(on side_pieces.bin: the header's `entrances`, `over_wall`, `held` and the pieces) and by the miniatures' census (closed_across_way, the
same function: its own copy deleted). T3 stays the side stage's placing rule (the corridors of the ways it frames, which also drop pieces
while laying); the drawn check reads the file. A way under another room's wall (`over_wall`, call A) is reported, never a failure.
facts.json exit.record's drawn_check names it. tests/test_exit_windows.py: made rooms (a piece across fails, beside or not closing
passes, an unflagged side is not asked, an over_wall way is reported) and the shipped bake. The `unknown`-direction exits: the edge
table's `unplaced` [{room, dir, to}] and the bake report's line "counts.unplaced: N ..." (EdgeTable.unplaced(); `counts` stays the tally
by kind, which test_edge_kinds and tools/edges_merge.py sum); edge_kinds_smoke holds it on a made exit. Needs the edge bake for the file.
Measured on main's shipped world (4a9c203e7): 80,900 sides with a flagged exit; 530 carry a closing piece across the window, 4 are
over_wall (reported), 526 fail: 73 the side's own record closes its own exit (70 unmapped voids: the side stage still closes a void face
with an exit; 3 drawn), 453 another key's piece across it (twin 149, neighbour 146, unlabelled 81, knob 35, others 42; 345 on the land,
108 in frames). The shipped test is red on them: real findings of the layout and the side stage, not of this branch; list in
<storage>/wide-1203/fix833c-STATE.md. Open: the side stage's closing rule for a flagged void (unmapped) face, and the 453 layout overlaps.

Slice hole 2b WIP (2026-12-04, fix/exit-census-833c; the coordinator: fix at the source, T3 and the census one rule): side_pieces.exit_way()
is the one window of every way (corridor_of() for a framed one, flagged_ways() for every other side with a flagged exit, city_ring.way_apart(),
the census's way_of()); side_small.shrink_ways() deleted (the scale is exit_way()'s). The pass clears every flagged window and T3 holds them all
but over_wall (calls A, D); a flagged unmapped void is held `open`, nothing laid. The census asks T3's own test (side_checks.corridor_hits())
on exit_way()'s corridor, on the stage's floors. Measured on a world copy (side_compose + side_pieces): T0-T10 0 but T3 2, unproven 4 as before;
the census 484 -> 200 (284 windows cleared, none new). Open: the 200 the census sees and T3 does not (kit walls of the world's storeys and
frames), T3's 2 (a bent way under another room's open way's run), the synthetic stage tests, a look at kit sides left with no piece (115 -> 163).
Notes: <storage>/wide-1203/fix833c-STATE.md.

Slice hole 2c (2026-12-04, fix/exit-census-833c, continuing 2b): one corridor source. side_pieces.verify()'s T3 writes each corridor it holds
(way_row(): exit_way()'s rectangle and `lets`, the keys it lets stand there) and side_frames.write() puts them beside side_pieces.bin in
side_ways.json.gz (ways_doc(): `ways` with each part's deck, `decks`; the header keeps its size); tools/place_walls_census.py
read_ways()/stage_ways()/way_hits()/across_ways() ask T3's own test on those only (exit_windows()
and the miniatures' closed_across_way); way_of(), plan_room() and FILE_SLACK deleted. A plank door's wall is laid before the checks (its head
slab lifted), so T3 asks it too. Call A widened (Decisions, 2026-12-04): a bent way that frames nothing yields to another room's closed face or
framed way on its line (757 east under the miniature 17538 west, 16000 north under 78758 south). side_compose.void_way(): a void face with an
exit is a way of its face at its window, compose() and the stage alike (side_frames.one_way() and its relay deleted; the 2b hold-open deleted).
Tests: tests/test_exit_window_stage.py (made maps: a flagged void face, a twin's and a neighbour's piece, over_wall, the yield),
test_exit_windows.py and test_place_walls.py on the stage's corridors; the shipped census test skips a world baked before side_ways.json.gz
(NEEDS BAKE). Measured on the world copy of package w6's inputs (side_compose + the stage; scratch 833c, before and after):
main's code T0-T10 0, unproven 4, kit sides with no piece 115; this branch T0-T10 0 (frames 0), unproven 4, census 0 = T3 0 (42,371 corridors),
miniature closed_across_way 0; flagged sides 80,900: windowed 80,768, over_wall 57 (reported), no window 75 (reported: 71 ways of frames held
`open` that frame nothing and get no corridor, 4 `aloft`); kit sides with no piece 120 (the 115 of main plus 5 ways whose line the facing room
now frames, T0 0 on them); land sides held open whole 122 -> 0. The header as before; side_ways.json.gz beside it. Open: the 75 flagged sides
with no corridor (the 71 frame ways framing nothing); the shipped census test needs the package bake. Notes: <storage>/wide-1203/fix833c-STATE.md.

Slice d (2026-12-04, wide2/cities; acceptance line 3 closed): every flagged exit has a corridor T3 holds, or is the marker of the wall over
it (`over_wall`, reported). The 75 sides with no corridor were: 71 LAND ways (not frame ways) whose face side_portals.split() dropped `open`
(FEAT.210: the room across is drawn inside this face's cell, the way is walked through the house's own side), and 4 ways of a tree room
(113498, `aloft`) in a frame storey that lays nothing. Now: split(..., through=) names each dropped face's far face; the stage keeps it
(result["way_through"]) and side_frames.ways_doc() writes the far face's corridor (the one T3 held) under the yard's face too; lay_storey()
gives a storey that lays nothing its flagged ways' corridors (flagged_ways(), way_row(w, ())), and ways_doc() names such a frame after the
header's (the census maps by name: no piece stands in it). The census fails a `no_window` row (exit_window_failures()); the sidecar carries
`version` 2 (side_frames.WAYS_VERSION), and the shipped census test skips an older one (NEEDS BAKE).
The frame rule (Cities): a way's frame stands only where its side closes. side_frame.frame_stands(rec, ps, land_closed) (a piece of the
side's own course, the land closing it, a free arch by the words, or a ford) and unframed(rec) (the entrance look names frame none); asked
by both frame_pieces() callers, side_pieces.candidates() (commit() writes the unframed record) and side_small.lay_at(); a kit doorway stands
with its modules or not at all already (side_kits.layout()). Map-wide it removes 4 frames (7 pieces): the cleft rocks of 7971 E, 113195 E,
18663 E and the posts of 123147 S (catacombs); 13 frame calls skipped in all (the rest laid no piece: gaps, secrets). The five rooms with
nothing laid since 2c (113317 N, 96845 N, 95211 N, 8044 E, 117667 N|119463 S) lay no piece and have no entrance row on this branch's
output: no frame stands there (the arch on the laptop's view is an older bake's).
Measured (side_compose + side_pieces on a copy of data/world, the map of package w6; scratch 833d, before = 404e139b1): T0-T10 0 both,
unproven 4 both, kit sides with no piece 120 both; pieces 785,086 -> 785,079; census corridors 42,371 -> 42,446, failures 0 -> 0 (= T3),
flagged faces 80,900: windowed 80,768 -> 80,843, over_wall 57, no_window 75 -> 0. Tests: test_side_frame (the rule), test_exit_windows
(a frame laying nothing, a yard's face, no_window fails). NEEDS BAKE: tests.test_exit_windows Shipped (sidecar version 2).
Notes: <storage>/wide-1203/fix833d-STATE.md.

Slice e (2026-12-04, wide6/cities; town_sides_smoke red on main 8c0f30ca5, Town 11215 "11541 south", town|nobody): FIX.834 batch 3 moved the
Grocery 11537 half a cell south so the one-way down off Tharbad's roof (11581 north, storey 2) lands in the Old Tower Street 11541 through
its south side; nobody stands across that side any more. The stage is right: it holds the corridor "11541:south|" (side_ways.json.gz) and
lays a numenorean wall with a gate gap there (side_pieces.bin); the edge row stays kind open (one-way climb). The test was wrong: it
excused a side with no exit of its own only by a room ACROSS with an exit in (reached(), a list read off the map), and missed a way in
from a room not beside it. One rule now: tests/town_edges.gd walked() reads the stage's corridors (every face of every corridor key) and a
side a way is walked through is never a side left open; town_sides_smoke fails where no corridors are read (a bake before FIX.833 d).
Not FIX.908 (frame land) nor FIX.907 slice 1. Notes: <storage>/wide-1203/tharbad-11541-STATE.md.

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 7049 7063 11701 (the Goal's walls over real exits: east, north, east)
Capture set-up: #hour 12.5

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: at 11701 (The Intersection) the east side is still a solid full-height wall with no opening, and the east exit arrow and its label ('-> The ...') point straight into it (11701-close x925-1100 y300-700; 11701-play-north x750-790 y360-470). That is the 'wall over a real exit (11701 E)' the user named. 7049 E is open ground with a tree (7049-close right). 7063 N ends at a bank above the river (7063-close y230-260), so I cannot tell from the pictures whether the north exit is kept. Daylight.

Look at: 11701 east side at eye height, daylight

Pictures:
- <storage>/verify/shots-1207-arch/FIX.833/7049-play-north.png
- <storage>/verify/shots-1207-arch/FIX.833/7049-play-south.png
- <storage>/verify/shots-1207-arch/FIX.833/7049-overview.png
- <storage>/verify/shots-1207-arch/FIX.833/7049-close.png
- <storage>/verify/shots-1207-arch/FIX.833/7063-play-north.png
- <storage>/verify/shots-1207-arch/FIX.833/7063-play-south.png
- <storage>/verify/shots-1207-arch/FIX.833/7063-overview.png
- <storage>/verify/shots-1207-arch/FIX.833/7063-close.png
- <storage>/verify/shots-1207-arch/FIX.833/11701-play-north.png
- <storage>/verify/shots-1207-arch/FIX.833/11701-play-south.png
- <storage>/verify/shots-1207-arch/FIX.833/11701-overview.png
- <storage>/verify/shots-1207-arch/FIX.833/11701-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (6062bac68d 2026-12-04 FIX.833 d: every flagged exit has a corridor T3 holds; a way's frame s); not re-verified by picture.
