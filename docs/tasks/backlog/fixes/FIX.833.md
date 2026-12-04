---
id: "FIX.833"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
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
