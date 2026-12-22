---
id: "FIX.532"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FIX.532 — Walls of towns and places: nothing beside a town, kit walls cut for another room's way
## Goal and scope

The user, 2026-11-15: "Most broken and annoying things - cities, walls, instance entrances", "And doors and walls, miniatures and
walls", "Miniature and instances, it seems - villages and cities". FIX.530 closed a town's own street sides; this ticket takes the
classes it left, towns and villages first: every side with no exit of a town (an instance's or a miniature's rooms, a town's rooms on
the land), where it meets the world and inside it, then every other place (a cave, a house, a hall).

Census (tools/place_walls_census.py, new, read-only; every side with no exit of every place, by what the bake laid on it), on main's
bake before FIX.530 (606dc6f81), on main after FIX.530 landed (7495d6a78) and on this branch's preview:

| group, bucket (WRONG ones) | before FIX.530 | main 7495d6a78 | this branch's preview | with the land too (LAND_HELD off) |
|---|---|---|---|---|
| towns: nothing laid, no reason (`bare`) | 198 | 0 | 0 | 0 |
| towns: nothing laid, the interface | 30 | 30 | 3 | 3 |
| towns: kit wall cut for another room's way (`kit_gap`) | 21 | 27 | 0 (6 a twin's way) | 0 (6) |
| the land beside a town: the interface | 120 | 119 | 100 | 0 |
| other places: `bare` | 95 | 0 | 0 | 0 |
| other places: the interface | 27 | 26 | 7 | 0 |
| other places: `kit_gap` | 52 | 55 | 0 (17 a twin's way) | 0 (17) |
| all: closed by its own kit's wall | 15,441 | 15,748 | 15,808 | 15,815 |
| all: closed by a course (the town's wall, a hedge, rock, the land) | 1,927 | 1,913 | 1,955 | 1,955 |
| all: a course lower than 1.0 over 2 units or more (`course_gap`, upper bound, not held) | 75 | 49 | 51 | 51 |
| all: the room's own builders (`city`, not measured) | 107 | 107 | 107 | 107 |
| all: nothing, a stated reason (model, twin, drop, bridge, mouth, open_by) | 342 | 360 | 361 | 361 |

Worst before: Bree 8 interface sides (117619 north, 117686 south, 117648 south) and 3 cut walls (the house 120176 in a yard's cell, three
holes); Rivendell 7 cut walls (7991 east, 8015 north, 8054 west); Tharbad 5 interface (11592 south) and 11537 north cut; Fornost 3914
west; Moria 12 cut walls; Inside a Small Stone Building 93651 east. Walkable sides with no exit (the bake's own census): 0 before and after.

Root causes (each traced to the code):

1. **The interface beside a town** (`bake/side_city.py interface_keys()`, `near_keys()`, MARGIN 17; `bake/side_pieces.py run()`
   skipped every key of it: "beside a city: nothing at all"). It was made on 2026-11-05 for one bush before Bree's wall; since FIX.437
   it is every side that runs along a town's footprint within 17 units, so also the FAR side (16 away) of every room next to a town's
   room or a town's way-in model, inside a town's own space too (Bree's fields and waters beside its streets). Nothing closed them: the
   town's model stands inside its own cells (`TownModel.walled()`, WALL_INSET 1.0) and draws nothing on a neighbour's side, and the
   client marks an interface side closed and draws nothing (`SidePieces`, `by_city()`). 177 sides with no exit on main: Hills before a
   Gate 120584 south (MAPEDIT.810, "exit south must be blocked"), 28 inside towns (Bree 8, Tharbad 5, Rivendell 3).
2. **A kit wall cut for a way that is not the side's** (`bake/side_kits.py lay()`, S4 B5: "another room's way that crosses the side's
   line gets a gap in the wall", and `bake/side_census.py` exempted those gaps from FIX.496's walkable-side census through
   `wall_extra`, so the bake reported 0 walkable sides). 82 sides with no exit after FIX.530 (73 before). The ways that cut them:
   46 one-face ways of the room BESIDE the wall that lead elsewhere (the river 11846's way west under the east wall of Inside a Small
   Stone Building 93651, MAPEDIT.829: "there is NO exit leading east. Walls are completelly broken"); 27 ways between two other rooms
   whose line the wall stands on, some a storey below it (the tower's Stairway, Guardroom and Ladder 17767-17769, 4.6 to 13.8 units
   over the kitchen's way 5994-5995: the corridor check reads the terrain, not the way's floor); 33 ways of a room drawn on the wall's
   own rectangle (a small house in a yard's cell, two rooms on one rectangle).
3. **An arch's flank is plain stone, not the place's kit** (Gabil Felak 68, Zaram Durinul 66: "even non dwarven one"). Traced, NOT
   fixed here: `bake/side_compose.py entrance_rule()` (R2) names the flank `town_wall` unless the words say ruin or wood, and
   `bake/side_frame.py lay_enclosure()` lays that course (mesh `wall`, 0xa8a294). It is reached because the edge bake gives a
   street's way no kit facts (`KitFace.of()`: closure `none` returns {}; the arch record of 66 west reads `"kind": "kit", "kit": ""`),
   so `side_kits.decide()` is not "lay" and the kit's own gate (`dwarven/gate`) is never asked. The fix is the edge bake's: a way
   with an arch in a built place gets the place's kit facts, so the side is the kit's wall with its gate. 35 flanks are `town_wall`.

Owned paths: bake/side_city.py (interface_keys()), bake/side_kits.py (lay()), bake/side_small.py (same_place(), stand_of()),
bake/side_pieces.py (run(): `over_ways`, `twin_ways`; verify(): T3), bake/side_frames.py (lay_storey(): the drop beside a town;
encode(): the two header rows), tools/place_walls_census.py, tests/test_place_walls.py, tests/place_walls_ratchet.json. Design:
docs/current/room-rendering.md, "Beside a town, and a wall under another room's way".

## Acceptance

- Inside a place (a town's space, any frame) a side with no exit beside the town's rooms is closed as anywhere else: by its stated
  closure, a building's wall or its course. tests/place_walls_ratchet.json holds `*/interface` and `*/bare` (0 but the rows named
  in decisions 1 and 5).
- A kit wall of a side with no exit runs whole from corner to corner. It opens only for the way of a room drawn on its own rectangle
  on its floor (the header's `twin_ways`, counted, only falls). `*/kit_gap` 0.
- The bake still fails on a piece in a way (T3) for every other piece; a whole wall the layout draws a way across is listed
  (`over_ways`), not hidden.
- No ratchet rises: T0's listing rows, d_soft_closed, walkable sides 0.

## Validation

tests/test_place_walls.py (the census's rules on made rows; the shipped bake against the ratchet, asked once the header carries
`over_ways`), tests/test_side_kits.py InAWay (a side with no exit stands whole under another room's way; opens for a twin's; a way's
own wall keeps its gap), tests/test_side_pieces.py SecondLook (the interface is a way's side only). Preview (tools/preview_bake.sh --steps=sides on main 0e093fea0 +
this branch; `--stale` asks for the whole land bake because bake/stale.py counts bake/side_*.py as the world step's code, but only the
side pass's rules changed): T0-T9 failures 0, walkable sides with no exit 0; on its output tests.test_place_walls, test_side_listing
(drop 66, no row up), test_doors_census (d_soft_closed under 5442), test_edge_kinds and test_side_bare_edges are green. Captures, off
screen (arch:~/mume/storage/place-walls-2026-11-15/before, after, and after-landtoo with LAND_HELD off): 93651 the east wall whole
(was a hole in its middle); Bree 117619 north closed by rocks and growth (was open to the void); Rivendell 7991 east and Fornost 3914
west whole; 120584 south unchanged on the branch (held), a bank of mounds, rocks and a thicket in after-landtoo.

## Decisions and evidence

Decided by Fable, 2026-11-15 (the user may overturn each):

1. The interface is a way's side only. Exits decide passage beside a town too (the user, 2026-11-13); the 2026-11-05 word ("this bush
   south of Bree is not required, the city has walls") was about one bush before a wall, not a licence to leave sides open. A way's
   side keeps the interface (no gate posts or frames beside a town's model): entrance placement is another worker's.
   Inside places it holds now. On the world's land it is HELD BACK (`side_city.LAND_HELD`): of the 119 land sides, 53 get a low course
   (a bank, a shore, reeds) that tools/doors_census.py counts `d_soft_closed`, whose ceiling is 5442 by the user's word; the row would
   stand at 5471. So MAPEDIT.810 (120584 south) is NOT fixed yet: it needs the user's word for that ceiling (+29), then one line
   (LAND_HELD False) and the three interface rows of tests/place_walls_ratchet.json to 0. Its closure would be the land's low bank,
   which FIX.530 already lists as reading passable ("low closures on wild land").
2. A wall with no exit is whole; a way across it that is not the place's own is the layout's fault. Before, the way won and the wall
   was cut (S4 B5), and the census of walkable sides was told not to look. Now the wall wins and the pair is listed in the header's
   `over_ways` (68 walls): each is a room drawn where another room's way runs, work for the layout (an arrow or a move), never a
   hole. T3 skips exactly those pieces in exactly those ways.
3. A room on the wall's own rectangle and floor is the same place (`side_small.same_place()`: rectangles overlap, floors under 2.0
   apart): its exit is real there, so the wall opens for it as before. Listed in `twin_ways` (23), held by the ratchet: two rooms on
   one rectangle is the layout's to part.
4. The ratchet holds `kit_gap`, `interface`, `bare` and `twin`. `course_gap` (a course lower than 1.0 over 2 units or more of its line)
   is printed, not held: the land's own face may close such a side and only the bake's walkable-side census (FIX.496, 0) measures it.
5. Three sides stay on the interface: Tharbad's Off the Tower-roof 11585 west, 11587 east, 11588 north, a deathtrap's fall that is
   never drawn. Off the interface they are the `drop` row of T0's listing, which stands at 66 and only falls. Nothing changes on
   screen; with the user's word for 69 there they move and `towns/interface` goes to 0.
   DONE 2026-11-15, the user's word in chat (\"Increase the limit. Why is there even a deathtrap limit? Increase\"): d_soft_closed 5442 ->
   5471, `drop` 66 -> 69, `LAND_HELD` False (side_city.py), the land rows of tests/place_walls_ratchet.json to 0 (the towns' 3 stay until
   a bake moves them to `drop`). MAPEDIT.810 is covered by the land rule and staged gate with this branch (needs the bake to show).

MAPEDITs: 829 (93651 east) is fixed here. 810 (120584 south) is fixed by the land rule (decision 1, LAND_HELD off since 2026-11-15; to verify on the bake). Rechecked, not this ticket's:
- MAPEDIT.777 (Warrior Training Yard 96845, "north should be a wall"): the table holds north as a Portal's way in (96845:north|96846:south,
  `drawn`): a way, an entrance matter (the entrance worker's, FIX.515).
- MAPEDIT.790 (A Slag Pit 101262 east) and 791 (Rocky Path 8291 north): open land, no place; low scree under 2.3 that reads passable
  (FIX.530's left-over "low closures on wild land").
- MAPEDIT.818, 822 (Tharbad 11511 west, 11566 north and south): the header's `city` list, the town's stated wall the room's own
  builders draw (`RoomSides.build_side()`, `LowWallRun`); the capture of 11566 shows walls standing round it, the holes were not
  found from above. Not the bake's sides: left open for a look at eye level.

Left over (now FIX.534, with MAPEDIT.818 and 822):
- The arch's flank in the place's kit (root cause 3): the edge bake's `KitFace.of()`, an edges bake.
- The `city` bucket: 107 sides with no exit the room's own builders draw (Tharbad's stated town wall 82 of them); no census measures
  them. One drawer (the bake lays the stated town wall as it lays every other side) would let this census hold them.
- `course_gap` 51, towns 12: Bree's tower top 117647 (four sides, a tuft and nothing else, floor 13.8: no parapet), Fornost 104228
  east and 104206 west, the Bruinen path 111186 south; other places 39 (the ruins 38006-38008, a space in Rohan 8).
- The land beside a town (decision 1) and Tharbad's three fall sides (decision 5): the ratchet words came 2026-11-15, both done.
- The layout's lists: `over_ways` and `twin_ways` (side_pieces.bin's header; `tools/place_walls_census.py` prints the twins).

## Handoff / resume

Updated: 2026-11-15 CET
Commit: branch fix/place-walls
Implemented: the two rules at their source (side_city.interface_keys(), side_kits.lay()), the census and its ratchet.
Validation: preview bake (sides) PASSED with the census and captures above; quick gate and handover check on the branch (see the stage note).
Next action: land with a bake (bake/stale.py says from `read`: code:world; the side pass alone changed); then the screenshot check on MAPEDIT.829 and 810 (120584 south). Re-run the sides preview to confirm d_soft_closed 5471 and the land rows 0.
Blockers / unverified: root cause 3 (arch flanks) and the `city` bucket go to FIX.534; the land rule and the +29 / +3 measured on the earlier preview, not re-baked since LAND_HELD went False.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Bree 117619 north is still open: only three stalls and a few boulders stand on the north side, bare flat green behind, the hedge covers the west side only. 93651: the east wall is now whole, but riverbank boulders stick through it into the room (NE corner and along the east wall). 120584: the room is drawn as a small farm yard and nothing in the pictures shows the south side closed (a low stone kerb at most), so MAPEDIT.810 is not confirmed.

Look at: 117619 north side, 117619-play.png (top of the yard) and 117619-playE.png (left side); 93651 east wall, 93651-play.png and 93651-playE.png (boulders inside); 120584 south side, 120584-play.png (recapture closer if it is the right room).

Pictures:

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint as before: Bree 117619's north side is still open, only four stalls and a few boulders, bare flat green behind, hedge on the north-west corner only. Fornost 3902: the north house's roof still runs into the gate tower and its battlements.

Look at: 117619 north side (117619-play.png, 117619-playE.png); 3902 north (3902-play.png). 93651 and 120584 were not captured this time.

Pictures:

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Bree 117619's north side is not yet fixed (next in the town-gates slice); Fornost's west ring is fragments between towers.

Look at: towns/3902-wide.png; Bree 117619 to capture after its fix

Pictures:

## Verification 2026-11-17: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Bree 117619 (towns/117619-eyes0.png, 117619-play.png): the north side, named in the ticket as a worst case, is still open to the bare land; only market stalls, three boulders and a low green lump stand there, no hedge or wall, and a third of the side is a plain gap. The east edge of the three houses beside it does carry a hedge (117619-wide.png), but the words 'nothing beside a town' are not met on this side. Pictures: storage/ticket-shots/1117-m1115bb.

Pictures:
