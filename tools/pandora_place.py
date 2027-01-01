#!/usr/bin/env python3
"""Place an AREA's rooms by the user's 2015 Pandora map (docs/current/map-knowledge.md, "The Pandora map").

MMapper's graph stays the truth: which rooms there are, which exits, which rooms are in the area. The Pandora map
is the consultant for 3D shape and heights: where a room stands among the others and on which storey. The tool
reads the matcher's output (tools/pandora_match.py: data/world/pandora_match.json), the areas
(data/world/pandora_areas.json) and MMapper's map. It wrote data/overlays/pandora.json, a shipped layer, until
2026-10-24: RETIRED (FEAT.109; the user: "Move them to readings, as 'once this used to be a source'"). Its positions
are lines of the hand layer (data/overlays/layout_hand.json) since, and the file is the record in
data/world/readings/retired/. The tool stays for what still uses it: drafts (--draft --out=FILE), place readings
(tools/place_reading.py imports it) and --check of the record. It SEEDS positions only (the user, 2026-11-01): its
lines lie in data/overlays/pandora_seed.json, under every reading and hand line. The surface placers (pandora_surface.py,
pandora_outdoor.py, pandora_grow.py) were deleted 2026-11-02. A run that would write the retired file refuses.

  tools/pandora_place.py --area=noc            writes the area's section (the other areas' are kept)
  tools/pandora_place.py --area=noc --report   the same, with the report
  tools/pandora_place.py --area=noc --dry      writes nothing
  tools/pandora_place.py --area=noc --check    exit 1 where the file on disk is not what would be written
  tools/pandora_place.py --selftest            a made-up area; needs no file
  tools/pandora_place.py --area=warrens --draft --out=/tmp/warrens.json
                                               a draft, for pictures before it is decided: into a file of its
                                               own, never the shipped layer
  options: --map=adra.xml --match=... --areas=... --out=... --pieces=beside|verbatim (over the area's `place.pieces`)
           --storeys=even|table (over the area's `place.storeys`: `even` leaves the table out)
           --draft: place an area that is still a draft, as a dry run: only with --dry or into an --out that is
           not the shipped layer

What is written for an area of kind `local_space`:

  spaces[<space>]            the space: `rooms` (the area's mask, MMapper's graph), `anchor`, `name`, `note`, and
                             `icon` where the area says one. The id is the area's `place.space`: the id of the
                             space the client's rules find for these rooms, which the entry is then laid over (the
                             rules' kind, skies and evidence stay; with `rooms` and `anchor` said it still stands
                             should the rules name theirs otherwise). Without `place.space` it is a space of its
                             own, `pandora:<area>`, with `origin` "pandora".
  rooms[key].position        {"at": [east, north, storey], "frame": <space>, "origin": "pandora", "evidence":
                             "pandora:mume2015:<pd id>"}: the CENTRE of the room's rectangle in cells of the space's
                             frame, floats, and its storey. No `was`: the place comes from Pandora, not from where
                             the client's stacking had the room.
  rooms[key].size            {"cells": [w, h], "frame": ...} only where Pandora draws rooms closer than a cell, or
                             where the room was stretched to meet a neighbour (8).
  rooms[key].elevation       half a storey (the area's `step`, 2.3) for an odd Pandora z; with `place.slopes` also
                             what a room written on its neighbours' storey stands over or under that storey's floor
                             (7).
  spaces[<space>].heights    "stated" where the area says `place.heights`: the rooms stand at the heights written, 0
                             where none is, and the client's own elevation rule raises none (OverlaySchema.HEIGHTS).
  spaces[<space>].floor      the area's `place.floor` where it says one: "cave", the cave's rock under every dry room
                             under rock whatever the room's terrain (SpaceFloor, RoomFloor.lay()). Said in the
                             areas, never derived: a stair up a tower is a local space too, and no cave.
  rooms[key].region          the area's `place.region` where it says one, for the rooms MMapper files under no area:
                             the client gives a room its region by its area (data/overlays/regions.json), so those
                             rooms had none and were lit, walled and floored as houses in open country.
  pandora.areas[<area>]      the numbers and the lists the tests and the cave floor read: `o`, `z_ref`, `step`,
                             `ground_storey`, `storeys`, `pieces`, the long exits, the ramps, the entries, and
                             `floor` and `region` {name, rooms} where the area says them; `lines`, the exits the
                             game draws as a line (with `kept` and its reason where the area lists one), and
                             `stretched`, `pulled` and `nested` where the no-lines rules did something; `stubs`, the
                             ways to another storey of the space, which the game draws as a stair or a
                             doorway and no line (9); with `place.slopes`: `slopes`, `sunk`; where a room stands
                             under its storey's floor without one (a `place.runs` ledge, 14): `sunk`; with
                             columns: `leans`, `columns`; with `place.cells`: `cells`, `snapped` (the storey parts
                             stood over the foot of their stair), `spread` (what moved against the entrance),
                             `spread_rooms`, `cut` (the rooms under a cell: none, or nothing is written); `held`
                             and `inside` where the area says them.
  spaces[<left>].taken_by    the area's space (and its space inside), for a left space the area's space stands inside
                             (`place.leaves` {"space", "inside": true, "why"}): the client counts the rooms those took and
                             not the rooms of the other spaces nested in it (LayoutPlacement.counted_rooms(), FIX.60).
  spaces[<left>].layout      "named", with a `note`, for every space the area says its rooms leave (`place.leaves`):
                             the client's rules found some of the area's rooms in that space with rooms that are NOT
                             the area's, and the area's entry takes them out of it. A space is stacked, boxed and
                             fitted by the rooms it holds, so the rooms left behind would be laid out anew and stand
                             elsewhere, though nobody placed them (the Trollshaws' troll caves, 167 rooms and 3 with
                             no area, stood 15 to 65 units from where they had been once the Troll Warrens' 64 rooms
                             had left patch:mume:13878962: its box was 13 cells shorter and its scale 0.48 for 0.32).
                             "named" has the client count every room the space names in its layout, those another
                             space holds too (LayoutPlacement.counted_rooms()): the rooms left stand exactly where they
                             stood. Said in the areas, never derived: the tool does not run the client's rules.
                             tests/pandora_outside_rooms_smoke.gd holds, for every area, that no room outside it
                             stands elsewhere for the area's section.
  spaces[<kept>].scale       the scale it has today, with a `note`, for every space the area says it keeps
                             (`place.keeps`, below): a neighbour the client fits to the cells the area's space
                             leaves free. A space the area both leaves and keeps gets both fields in one entry.
  spaces[<rejected>].state   "rejected", with a `note`, for every space the area turns down (`place.rejects`, below).
  spaces["pandora:<area>:inside"]  the space inside, where the no-lines rules made one (12): `rooms`, `anchor`,
                             `display` "portal", `origin`, `evidence`, and the area's `floor` and `icon`; its rooms'
                             `position.frame` is this space, and they are listed in the area's space too.

The area's `place` (data/world/pandora_areas.json), every field optional: {"space": id, "anchor": the id of the
anchor or check the space is entered by, or {"room", "exit", "to"} said outright, "name", "icon", "pieces": "beside" |
"verbatim", "o": [x, y], "z_ref": z, "floor": "cave" | "rooms", "region": a region of the client's, "storeys": {z:
storey}, "columns": [{"from", "exit", "to"}], "also": [rooms], "moves": [{"from", "exit", "to", "by": [east, north,
storeys], "why", "rooms": [rooms], "height": "kept"}], "heights": "stated", "slopes": true, "pieces_max": rooms, "lines": "none", "lines_kept": [{"from",
"exit", "why"}], "stretch": "passages" | "any", "stretch_max": cells, "leaves": [space | {"space", "inside", "why"}], "cells": "whole", "inside": "none",
"held": [rooms], "release": [{"room", "why"}], "keeps": [{"space", "scale", "why"}], "rejects": [{"space", "why"}], "runs": [{"from", "exit", "to",
"bearing", "rise", "rooms", "why"}]} (`storeys`: 2 below, `columns`: 6, `slopes`: 7, `lines`: 8 to 12,
`pieces_max`: 3, `cells`: 13, `inside`: 12, `runs`: 14).
`keeps` are spaces that are NOT the area's and stand beside it: the client fits a miniature over or under its anchor to
the free cells there, the larger space first, so a space placed by Pandora, whose top storey takes other cells than
it did, leaves a neighbour fitted after it more room or less, and that one is drawn at another scale and stands
elsewhere though nobody placed it (the valley under the Narrow Ravine freed a row of cells, and the five rooms under
the road beside it grew from 0.75 to full size and moved 2 to 10 units). The area says each such space and the scale
it has today, and the placer writes it that `scale` with a note of its provenance: it stands where it stood. Said in
the areas, never derived: the tool does not run the client's rules; the space's smoke names a neighbour that moves.
`rejects` are spaces the client's rules find among the area's own rooms, inside the area's space, that Pandora's
layout of those rooms replaces (Tharbad's dungeons: the rules' keep of the Hall of the Assassins and two barrows the
client fitted as miniatures over the rooms Pandora places; the user, 2026-10-04: "Pandora wins"). The placer writes
each `"state": "rejected"` with a note of its provenance, in this layer, so that the turning down goes with the area's
section: written and dropped with it, and tests/pandora_outside_rooms_smoke.gd's layout less the section has the
rules' spaces back. Only spaces whose rooms are all the area's belong here (the smoke holds that no room outside the
area moves). Said in the areas, never derived: the tool does not run the client's rules.
`held` are rooms the space names that a smaller space INSIDE it holds (the goblin caves under the slopes of the Misty
Mountains: the client's rules find the 17 rooms under rock as a cave of their own, entered down from a room of the
patch of 22 open-air rooms that names all 39). They are written in the space's `rooms`, so that the space still claims
them and the cave stays nested in it, and are never placed: they stand in their own space's frame. Said in the areas,
never derived: the tool does not run the client's rules.
`heights: "stated"`: the space says its heights are stated (`spaces[<space>].heights`). In a space placed by Pandora
the placer's heights are the truth, and the field keeps the client's own rule out (MapElevation.Solver.find_pairs()):
that rule pairs two rooms of one storey joined by a way up or down and raises one of them, and the rooms of its name
with it, on top of Pandora's storey (Moria: 15 rooms). Until 2026-10-02 every room said an `elevation` for that, 0.0 on
its floor: 1,372 stated zeros.
`moves` are said by hand for the one case Pandora cannot answer: MUME grew rooms since 2015 where Pandora's drawing
has no room for them (the Old Orc Caves: three rooms north of the Dark Cell, where Pandora has the Burrow). The
rooms behind the exit named, the part cut off when that exit is, are moved as a whole, in Pandora's shape, and the
exit is then long and listed. MMapper made the same room by drawing that exit longer. A row may say its `rooms`
outright in place of "the rooms behind the exit" (Moria: the Hidden Stair's first chamber beside Durin's Bridge, whose
stair leads on into the deeps), and `height: "kept"`: the rooms stand as high as they stood, each storey moved taken
from their `elevation`, as 7 writes a level part on its neighbours' storey where its cells are free.
`release` ([{"room", "why"}]) are rooms of the area that are NOT rooms of its space: nothing is written for them and
the space does not name them; a hand's position in a layer over this one stands them in the world (Moria: Durin's
Tower and the peak of Zirakzigil on the Silvertine's summit; the user, 2026-10-09: "May be that room should be simply
rendered outside?"). The opposite of `also`.
`also` are rooms of the space that are not the area's, another area's or none's: the client's space holds them with
the area's rooms (the Troll Warrens: Rocky End, the open room before the door, which MMapper draws on the cave's
sheet, and the nook off it; the space is entered into Rocky End. Moria: The Great Gates, the Redhorn Pass's room
that MMapper draws on Moria's sheet). They are written as rooms of the space and derived from their neighbours
(4), never placed by Pandora, whose place for them is in the country outside. (Moria's first dry run called them
`with`.)

How a room is placed:

1. x, y: one cell is two Pandora units, `cell = (pd - o) / 2`. `o` is the most common `pd - 2 * mm` of the area's
   rooms, so most rooms keep the cell MMapper gives them and the frame reads as MMapper's sheet does. Pandora's
   own coordinates place the room, not MMapper's: the area need not be one translation of Pandora.
2. z: `storey = floor((z - z_ref) / 2)`, and an odd `z - z_ref` adds half a storey as the room's `elevation`.
   `z_ref` is the most common Pandora z of the area, so its main floor is the space's ground storey (written as
   MMapper's level of that floor, `ground_storey`). A space is drawn apart and entered by cuts: what matters is
   that it is consistent inside, not how deep it lies under the rooms it is entered from. The report says how
   deep Pandora draws each way in.
   `place.storeys`, a table {Pandora z: storey}, takes the rule's place where an area draws whole floors at odd z
   or floors that are not two z apart (Moria): every z of the area's rooms is in it, a room stands on the storey
   its z is given, less the storey of `z_ref`, and none is raised. Two z given two storeys never share one.
3. Pieces (`place.pieces`, "beside" unless said). Pandora draws some exits long. Where cutting those leaves a
   part of the area joined to the part with the entrance by long exits only, Pandora drew that part away from its
   door, for the sake of the country over it (NOC's mines stand under the Slag Pit, 27 cells and 9 storeys from
   the door they are entered by). Such a piece keeps Pandora's shape and is moved as a whole so that the door is a
   step again: the room beyond it stands across the side the exit names, level (or a storey over or under for a
   way up or down). Only where every room of it then stands clear of the others; otherwise it stays where Pandora
   draws it, and either way the report says so. "verbatim" moves nothing. A way up or down that Pandora draws
   to the next storey and a cell aside (`slanted`) is no such exit: it is a stair that leans, the client draws it
   towards that side (RoomLayout.toward_side()), and the rooms either side of it are one part.
   `place.pieces_max`: a part of more rooms than that is a floor of its own and keeps Pandora's depth, whatever
   its door (tried on Moria, where "beside" alone moves the top floor 13 storeys down; not used there).
4. Only rooms matched at `high` take Pandora's place. A room MMapper split (several rooms of the area on one
   Pandora room) keeps one room there, and the others are spread from it by MMapper's offsets. A room without a
   pair, or matched at medium or low, is INTERPOLATED from a neighbour already placed (an exit either way), the
   neighbours tried in order (placed from Pandora first, then by id), and for each:
     a. a cell from the neighbour along the exit (straight over or under it for a way up or down), where free;
     b. half a cell from it along the exit, where no room stands nearer than half a cell: the sizes (5) then cut
        the room in between its neighbours;
     c. for a way up or down whose cell over or under the neighbour is taken: the next storey all the same, a
        cell aside where one is free, the side MMapper draws the room on first (the way is then `slanted`);
     d. the neighbour's place plus MMapper's offset between the two rooms, where free;
     e. the free cell nearest that.
   Where a neighbour is joined by several exits, the direction both rooms say (the room's own exit and the
   neighbour's way back) goes before one only one of them says: a twisted exit (a tunnel whose way east leads to the
   room west of it) would stand the room on the wrong side of its neighbour.
   Two rooms Pandora draws on one spot and storey: the first keeps it, the other is interpolated.
5. Sizes. Two rooms of one storey nearer than a cell would overlap (Pandora draws kennels and pens half a cell
   apart). The line between them is drawn half way, across the axis they are further apart on (the axis of their
   exit where both are alike), and each room is its cell cut by its lines: no gap is left, so a room still stands
   across the side its neighbour's exit names. `at` is the centre of what is left.

6. Columns (`place.columns`, [{"from": room, "exit": "u" | "d", "to": room}]): the rooms on the way from `from` by
   that exit as far as `to` stand a storey a room over (under) `from`, whatever Pandora draws: a stair of rooms
   alike that the matcher cannot tell apart, or one Pandora draws shorter than it is climbed (Moria's Endless
   Stair, which the client stacks a storey a room). Each room stands over the one before where that cell is free,
   else a cell north, south, east or west of it: the stair leans there (`slanted`, as in 3; never on the diagonal,
   which the client's stair has no side for), and the layer's `leans` say where and what stood in its column. Of
   the ways up that are free on every storey the one with the fewest leans is taken, then the longest run without
   one (lean_path()). Only where there is none the column stands where Pandora draws most of its rooms, and the
   step from `from` is then long. They are placed before the pieces and the derived rooms, so what stands beyond
   `to` is derived from the column's end; a column's rooms are not moved by 7. A column may say its `way`, the kind
   of stair it is (WayShape.KINDS: "winding"), written as each room's `ways` for its way up and its way down.
7. Slopes (`place.slopes`, with `place.heights: "stated"`). The client walks a compass step only between two rooms
   of one storey, and runs the ground between two joined rooms of a storey as a slope whatever their elevations.
   With rule 2 alone a passage that climbs along the ground crosses storeys: a room at z 1 under a floor is a
   storey under it and raised half a storey, 2.3 units from the floor and a cut all the same. So a level part (the
   rooms of one height joined along the ground, a step apart) is written on the storey over or under its own where
   that makes more exits a step than it unmakes, its height kept: `elevation` = its height less that storey's, a
   storey (2 z) at most either way, negative where it is sunk. What counts as a step: a compass exit between rooms
   of one storey (COMPASS_WEIGHT each, since a level exit is never to be a storey's jump); a way up or down to the
   next storey at most a cell aside, or to a room of its own storey (shown()). The part with the largest gain goes
   first, then the smallest, and so on until none gains; only where every room of it stands clear on that storey.
   Where two floors of many rooms are joined along the ground with no room between, neither moves and the exit
   is a passage to another storey: no line, a doorway and its words (9), listed in `stubs`.

8. No exit drawn as a line (`place.lines: "none"`; the user, 2026-10-01, on the arrow across the Old Orc Caves: "This
   type of arrows shouldn't be there at all"). The game draws a line or an arrow for an exit whose rooms do not meet
   (ExitLines.jump()): a compass exit to anything but the room whose rectangle stands across that side on the same
   storey (RectIndex.stands_across(): within 0.02 of the side, sharing a quarter of a cell of it or half the shorter
   side), a way up or down to anything but a room of the next storey at most a cell aside (between the cells the
   rectangles' centres stand in) or a room of the same storey at most 3 cells aside. Placement.jump() is that test in
   Python, on the rectangles written.
9. A stair, no line (the game's rule since 2026-10-02, FarWays; the user: "A stair, no line: draw the stair or shaft
   going up or down out of the room and stop there: no line across the map to the far floor"). A jump between two
   storeys of one space is no line: the room shows its own stair, shaft or doorway, a storey tall, and says in words
   where it leads. Placement.stub() is that test, Placement.line() a jump that is no stub. Every line is listed under
   `lines` and every stub under `stubs`, whatever the area says, and the smokes hold both lists against the game's own
   on the real layout. With `place.lines: "none"` the area promises there are no lines, the tool refuses to write
   while one is left that the area does not list in `place.lines_kept` [{"from", "exit", "why"}], and the rules
   below apply, each general, in this order. They close JUMPS, stubs among them, where they can: a stair that stands
   over its foot is better than one that only says where it leads.

3b. Pieces: a piece that would stand in other rooms at its door moves all the same, without the rooms that would
    and without those they cut off from the door; those stay where Pandora draws them (12).
10. Stretch. A level compass exit between two rooms of one storey that do not touch is closed by making a room
    longer along it: a tunnel three cells long is a room three cells long (`size`, and the centre moved).
    `place.stretch: "passages"` (the rule unless said): the two stand in line with only free cells between, and the
    room that is a passage stretches: by its name (tunnel, passage, corridor, crawlspace, gallery, shaft, stair, path,
    trail, road, bridge) before its terrain (TUNNEL, ROAD); two alike meet half way; a room that is neither, or has a
    way up or down (its stairwell stands at the room's middle), never; none past `place.stretch_max` cells (3). A
    stretch that removes no jump is not made.
    `place.stretch: "any"` (a city of halls, Moria): any room stretches, each half way, or the one alone where the
    other may not (a room the space is entered by keeps its cell; a room with a stair keeps its middle in the cell the
    stair leads to; no room grows into another or beyond MAX_SIZE cells); a room Pandora draws on the diagonal is
    widened half a cell to share the side; shortest exits first. A stair to the next storey that Pandora draws more
    than a cell aside is met the same way: a room is stretched towards the other until their middles are a cell
    apart, and the stair is one that leans. Then, for what is still a line (bend_exits()), the first that closes it
    and opens no exit that was a step: the room on another side than the exit names is tucked (the room it leads to
    cut to the half of its cell on that side, the room itself run on under it); a room in the way is passed (the
    stretched room made a strip along the side of the obstacle's cell, the obstacle cut by as much); a room far off to
    the side is met by a room stretched along the exit and the other across it, an L of two rooms.
11. Pull. A way up or down that is still a jump, one end of which is the END of a passage (one compass exit inside),
    is closed by moving that end along the passage until it stands over or under the other end, at most a cell
    aside, where the cells on the way are free; the passage's rooms in line behind it grow and shift in turn.
12. A space inside. The rooms still joined to the rest by jumps only become a space of their own inside the area's
    (`spaces["pandora:<area>:inside"]`, `display: "portal"`, entered by the two-way door nearest the entrance), where
    Pandora draws them: their doors are then crossings between two frames, which have their own door and no line.
    One such part at most, and only where every one of its doors is a way up or down: a level door would become a
    cut where one walks. Otherwise none is made, the lines stay, and the tool says why. `place.inside: "none"`:
    none is made whatever the doors: open-air slopes a stair of three storeys leads up to are no cave inside a cave,
    and their stair is a stub (9).
13. Whole cells (`place.cells: "whole"`; the user through the coordinator, 2026-10-02: rooms Pandora would cut
    under one cell "are stood a step apart"). Pandora gives which room stands on which side of which, on which
    storey and how high; its half cells are how its own editor shows what the world leaves no room for, and the
    unit here is the whole cell. Two things are done, before 5 and 7.
    First, a storey part under a cell aside from the foot of its stair is stood over it (snap()). Pandora's 3D view
    hides a room under the room over it, so a tower's top room, a hut's cellar and a pit are drawn half a cell off.
    Left so, the client rounds the offset by the cell a room's middle stands in: half a cell east still reads as a
    stair over its foot, half a cell west or south as one that leans; and the Dark Tower's top room, half a cell
    east, made the tower's model take three more cells of the world. A part moves where every stair to the parts
    already settled (outward from the entrance's, which stays) is drawn the same way under a cell aside both east
    and north, and it then stands clear.
    Second, no room is cut under a cell. Pandora squeezes rooms where the world round them leaves no room (a hut
    half a cell wide between a landing and a stream, four rows of a village in a cell and a half); 5 cuts them, and
    a room cut so is drawn at that scale. Instead (spread()): two rooms of a storey that stand
    nearer than a cell both east and north are stood a cell apart along the axis 5 would cut across. The squeezed
    coordinate moves, and with it every coordinate that then stands in its way (a room nearer than a cell across the
    axis keeps the distance Pandora draws, or a cell): on every storey alike, so that a room stays over the room it
    stood over and a row stays a row; a coordinate nothing pushes stays, so two rows Pandora draws half a cell apart
    with no room of one in the way of the other become one row. East then north or north then east, pushed on or
    back: the way that leaves no pair squeezed, then moves the fewest rooms, then leaves the smallest box. The room
    the space is entered by keeps its place. The level gaps this opens are closed by 10 (say `stretch: "any"`), and
    of 10's bends the two that cut a room (tuck, pass) are not tried. The tool refuses to write while a room is
    under a cell. Where Pandora's squeeze or its half-cell stair is all that differs from MMapper's sheet, the result
    is the client's own layout of today (the ruined village with the lime-kiln, the hut at the End of the Path, the
    Dark Tower, the filthy cave, the abandoned hut: tools/pandora_spaces.py says `identical in whole cells`), and no
    area is made for it.

14. Ways along the ground (`place.runs`, without `place.heights`; the user, 2026-10-02: "The same rooms ... may be
    underground rooms, but may also be on the slope of a mountain. Serpentine like ... For the layout you could spread
    the upper and lower rooms a bit on an x or y axis as well"). Pandora stacks what lies over each other, and so
    does the client's own layout; whether a way up or down is a shaft or a path up a hillside only the rooms' text
    says. A place reading (tools/place_reading.py, docs/tasks/place-readings/DESIGN.md) says it for each way, and
    `place.runs` are the ways it found to run ALONG the ground: [{"from": room, "exit": "u" | "d", "to": room,
    "bearing": "n" | "e" | "s" | "w", "rise": units, "rooms": [rooms], "why"}]. The room the way leads to is written
    on the storey of the room it leaves, a cell from it on the side `bearing` (unsaid: the side MMapper draws it on,
    where its sheet has the two side by side), its height kept as its `elevation` (as 7 and `height: "kept"` do), or
    `rise` units over (under) the room left where the row says one (the text's "hop down", a dais: Pandora gives an
    order of heights, not a measure). The rooms that go with it move as a whole in Pandora's shape: the rooms behind
    the exit, the part cut off when it is cut, or the row's `rooms` said outright where that part is joined to the rest
    another way. The room the space is entered by keeps its place: where it lies behind the exit, the rest moves the
    other way. Rows apply in order, after the derived rooms are placed and before 13 and 7. The tool refuses a row
    whose rooms would stand in others. Where the rows leave the whole space on one storey, that storey is numbered so
    that the largest `elevation` is the smallest (a mountainside of two and a half storeys stands between -4.6 and
    6.9 of its middle storey; the client holds an `elevation` to 9.2 either way), and it refuses an `elevation` past
    that. Every room then says its `elevation`, 0.0 on its floor, and the space says no `heights`: the client's own
    rule (MapElevation.Solver.find_pairs()) must find the two rooms of such a way as a pair to draw its LEDGE
    (docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures"), which a space of stated heights has none of, and a hand's elevation on every room is
    what keeps that rule from raising any. The lower room of each way says `climb: {"rise"}`, the difference of the
    two elevations, where the client can draw a ledge: the two rooms side by side (the cells their centres stand in
    share a side), the lower room's own way up leading to the upper, no exit along the ground between them. `runs`
    lists every row with what moved and whether its way is a ledge.

Nothing else is forced: an exit Pandora draws long inside one part stays long and is listed (`long`), and a way in
that does not land where the plan expected is reported (`entries`). Exit code 1: the area is refused by the
matcher, is a draft (but with --draft and a file of its own), is no local space, or two rooms still share a place.
"""
import argparse
import collections
import json
import math
import os
import re
import sys
sys.path[:0] = [os.path.dirname(os.path.dirname(os.path.abspath(__file__))), os.path.dirname(os.path.abspath(__file__))]  # the project (the package bake), then tools/
from bake.shared import exit_rule  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)
import vocab_directions as ways  # noqa: E402

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

ROOT = store_paths.ROOT
SCHEMA = 3                  # OverlaySchema.SCHEMA_V3 (these layers are read into schema 4)
ORIGIN = 'pandora'          # OverlaySchema.LINE_ORIGINS, SPACE_ORIGINS
SOURCE = 'mume2015'         # the evidence's name for pandoramapper210_530/mume.xml
UNITS = 2                   # Pandora units to a cell
STEPS = 2                   # Pandora z steps to a storey
MIN_SIZE = 0.25             # MapLayout.ROOM_SIZE_MIN
LONG = 1.5                  # cells: an exit between rooms further apart is long
MAX_SIZE = 6.0              # MapLayout.ROOM_SIZE_MAX
BESIDE_GAP = 0.02           # MapLayout.BESIDE_GAP: how far past a side a room may start and still stand across it
BESIDE_OVERLAP = 0.25       # MapLayout.BESIDE_OVERLAP: the least two rooms share of a side to stand across it
STEP_REACH = 3              # ExitLines.STEP_REACH: a way up or down to a room of its storey this near is a step
DEBUG = bool(os.environ.get('PANDORA_BEND_DEBUG'))
PART_MAX = 10               # bend_exits(): the most rooms behind an exit that are moved as a whole to stand at it
MEET_OVERLAP = 0.5          # cells: how much of a side two rooms share once one was widened to meet the other
HEIGHTS = ("stated",)
COMPASS_WEIGHT = 2          # settle_slopes(): a compass exit that spans two storeys weighs this many ways up or down that do
LINES = ('none',)           # `place.lines`
STRETCH = ('passages', 'any')   # `place.stretch`
CELLS = ('whole',)          # `place.cells`
INSIDE = ('none',)          # `place.inside`
REACH = 9.2                 # MapElevation.HAND_REACH, OverlaySchema's `elevation`: how far a room may stand off its storey
CLIMB_RISE = (0.3, 13.8)    # OverlaySchema.CLIMB_RISE: the least and the most a ledge may be asked to rise
# A room that is a way from one place to another by its name: the one a long exit is stretched along (stretch()).
PASSAGE = re.compile(r"\b(tunnels?|passages?|passageways?|corridors?|crawlspaces?|crawlways?|galler(?:y|ies)|shafts?|"
                     r"stairs?|staircases?|stairways?|paths?|trails?|roads?|bridges?)\b", re.I)
PASSAGE_TERRAIN = ('TUNNEL', 'ROAD')
EPS = 1e-6
STEP = {'n': (0, 1), 's': (0, -1), 'e': (1, 0), 'w': (-1, 0)}
RISE = {'u': 1, 'd': -1}
SIDE = ways.names()
BACK = ways.opposite(letters=True)
PIECES = ('beside', 'verbatim')
STOREYS = ('even', 'table')
FLOORS = ('cave', 'rooms')  # OverlaySchema.FLOORS
LAYOUT_NAMED = 'named'      # OverlaySchema.LAYOUT_NAMED
COMMENT = [
    "GENERATED by tools/pandora_place.py from data/world/pandora_match.json (docs/terrain-pandora-plan.md, P4). Never edit by hand: run the tool again.",
    "The rooms of an area placed by the user's 2015 Pandora map: `position.at` is the centre of the room's rectangle in cells of its space's frame ((pd - o) / 2), its third number the storey (floor((z - z_ref) / 2)); `elevation` is half a storey for an odd Pandora z; `size` only where Pandora draws rooms closer than a cell.",
    "MMapper's graph stays the truth; Pandora is a consultant for 3D shape and heights. This layer lies over spaces.json and under the user's overlay, which wins field by field.",
]


def front_room(entry):
    """The map id (a string) of the room outside a space of the bake answer that its main way ("<room> <direction>",
    `front`) is entered from; "" for a space entered from nowhere."""
    front = str(entry.get('front', ''))
    return front.rsplit(' ', 1)[0] if ' ' in front else ''


def front_anchor(entry):
    """front_room() as a map id (int), None when the space has none or it is no map id."""
    room = front_room(entry)
    return int(room) if room.lstrip('-').isdigit() else None


def number(value):
    """A coordinate as the file writes it: to a thousandth, never -0.0."""
    value = round(float(value), 3)
    return 0.0 if value == 0 else value


def centre_cell(x, y):
    """The cell a rectangle's centre stands in, as the client counts it (RectIndex.centre_cell()): what makes two
    rooms of neighbouring storeys a stacked pair (RoomLayout.stacked())."""
    return (math.ceil(x - 0.5 - 0.001), math.ceil(y - 0.5 - 0.001))


class Moved(dict):
    """Where the rooms stand with a few of them moved: the points `moved` over the points `base`."""

    def __init__(self, base, moved):
        super().__init__(moved)
        self.base = base

    def __missing__(self, key):
        return self.base[key]
def stands_across(rect, other, d):
    """Whether `other` stands across the side `d` of `rect`, both (x, y, w, h) on one storey, as the client asks it
    (RectIndex.stands_across(), MapLayout.beside()): it reaches into the strip BESIDE_GAP deep beyond that side and
    shares BESIDE_OVERLAP of the side, or half the shorter of the two."""
    west, east, south, north = rect[0] - rect[2] / 2, rect[0] + rect[2] / 2, rect[1] - rect[3] / 2, rect[1] + rect[3] / 2
    o_west, o_east, o_south, o_north = other[0] - other[2] / 2, other[0] + other[2] / 2, other[1] - other[3] / 2, other[1] + other[3] / 2
    strip = {'e': (east, east + BESIDE_GAP, south, north), 'w': (west - BESIDE_GAP, west, south, north),
             'n': (west, east, north, north + BESIDE_GAP), 's': (west, east, south - BESIDE_GAP, south)}[d]
    if not (o_west < strip[1] and o_east > strip[0] and o_south < strip[3] and o_north > strip[2]):
        return False
    if d in 'ew':
        along, shorter = min(north, o_north) - max(south, o_south), min(rect[3], other[3])
    else:
        along, shorter = min(east, o_east) - max(west, o_west), min(rect[2], other[2])
    return along >= min(BESIDE_OVERLAP, shorter * 0.5) - 0.0001


class Placement:
    """One area laid out. `mm` are MMapper's rooms (pandora_survey.load_mmapper()), `members` the area's rooms in
    the mask's order, `pairs` {room: {'pd', 'conf', 'method', 'pd_at'}} the matcher's pairs of them, `entrance`
    the room the space is entered by. What comes out: `point` {room: (x, y, storey)} where each room stands, in
    cells; `rect` {room: (x, y, w, h)} its rectangle (centre and size) once the sizes are cut; `elevation`;
    `how` {room: {'by': 'pandora' | 'interpolated' | 'split', ...}}; `pieces` what was moved as a whole."""

    def __init__(self, mm, members, pairs, step=2.3, o=None, z_ref=None, entrance=None, pieces='beside', also=(), moves=(),
                 lines=None, stretch_max=3, table=None, columns=(), slopes=False, fixed=(), pieces_max=None, stretch='passages',
                 cells=None, inside=None, runs=()):
        self.mm, self.members, self.pairs, self.step = mm, list(members) + list(also), pairs, float(step)
        self.table = {int(z): int(storey) for z, storey in table.items()} if table else None
        self.outside = {m: "a room of the space, not of the area" for m in also}     # `place.also`
        self.inside = set(self.members)
        self.point, self.rect, self.how, self.elevation = {}, {}, {}, {}
        self.reason, self.first_of, self.pieces, self.leans = {}, {}, [], []
        self.late = []                           # (room, by): the rooms of `place.moves` that are derived, moved after interpolate()
        self.sloped = {}                         # room -> its row of `slopes`
        self.unmet = {}                          # (from, exit, to) -> why the two rooms' rectangles could not be made to meet
        self.fixed = set(fixed) | set(also)      # the rooms the space is entered by, and the ones not the area's: never stretched
        self.no_lines, self.stretched, self.pulled, self.nested, self.nest_refused = lines == 'none', {}, {}, None, ''
        self.frame = {}                                 # room -> 'nested' for the rooms of the nested space (nest())
        self.stretch_any, self.stretch_max = stretch == 'any', float(stretch_max)
        self.met = []                                   # what stretch() met where `place.stretch` is "any" (meet_exits())
        self.whole, self.spread_rows, self.spread_by = cells == 'whole', [], {}     # `place.cells` (13): spread()
        self.snapped, self.snap_by = [], {}             # and snap(): the storey parts stood over the foot of their stair
        self.no_inside = inside == 'none'               # `place.inside`: nest() makes no space inside
        self.bent = []                                  # and what it bent after that (bend_exits())
        self.ran, self.run_by = [], {}                  # `place.runs` (14): the rows as applied, and room -> what moved it
        direct = [m for m in self.members if self.direct(m)]
        self.o = tuple(o) if o is not None else self.modal(
            [(pairs[m]['pd_at'][0] - UNITS * mm[m]['x'], pairs[m]['pd_at'][1] - UNITS * mm[m]['y']) for m in direct])
        self.z_ref = z_ref if z_ref is not None else self.modal([pairs[m]['pd_at'][2] for m in direct])
        # MMapper's level of the rooms on Pandora's ground storey: what storey 0 is written as, so that the frame's
        # levels stay MMapper's where the two agree (MapLayout.lay_out() keeps the entrance's storey there).
        self.ground = self.modal([mm[m]['z'] for m in direct if self.cell(pairs[m]['pd_at'])[2] == 0]) or 0
        self.links = collections.defaultdict(list)      # room -> [(neighbour, the direction from the room to it)]
        self.ways = []                                  # (from, direction, to): every exit inside the area
        for a in self.members:
            for d, targets in sorted(mm[a]['exs'].items()):
                if d not in STEP and d not in RISE:
                    continue
                for b in targets:
                    if b in self.inside and b != a:
                        self.ways.append((a, d, b))
                        self.links[a].append((b, d))
                        self.links[b].append((a, BACK[d]))
        self.entrance = entrance if entrance in self.inside else None
        self.place_direct(direct)
        self.columns = [self.column(row['from'], row['exit'], row['to']) for row in columns]
        self.pieces_max = pieces_max
        if pieces == 'beside':
            self.move_pieces()
        for a, d, b, by, why, *more in moves:
            self.move_part(a, d, b, by, why, *more)
        self.interpolate()
        for m, by in self.late:
            self.point[m] = tuple(self.point[m][i] + by[i] for i in range(3))
        for row in runs:
            self.ran.append(self.run_along(*row))
        if runs:
            self.one_storey()
        if self.whole:
            self.snapped = self.snap()
            self.spread_rows = self.spread()
        self.slopes = self.settle_slopes() if slopes else []
        self.tile()
        if self.no_lines:
            self.stretch()
            self.pull()
            self.nest()

    def direct(self, m):
        return m in self.pairs and self.pairs[m].get('conf') == 'high'

    @staticmethod
    def modal(values):
        if not values:
            return None
        count = collections.Counter(values)
        return min(count, key=lambda v: (-count[v], v))

    def cell(self, at):
        """Pandora x, y, z as a point in cells, a storey and the elevation over it."""
        up = at[2] - self.z_ref
        if self.table is not None:
            if at[2] not in self.table or self.z_ref not in self.table:
                raise SystemExit('place.storeys says no storey for the Pandora z %d' % (at[2] if at[2] not in self.table else self.z_ref))
            return ((at[0] - self.o[0]) / UNITS, (at[1] - self.o[1]) / UNITS, self.table[at[2]] - self.table[self.z_ref], 0.0)
        storey = math.floor(up / STEPS)
        return ((at[0] - self.o[0]) / UNITS, (at[1] - self.o[1]) / UNITS, storey, (up - storey * STEPS) * self.step)

    def apart(self, a, b):
        """How far two points of one storey are apart, as the larger of east and north; inf on two storeys."""
        return max(abs(a[0] - b[0]), abs(a[1] - b[1])) if a[2] == b[2] else math.inf

    def clear(self, at, least=1.0, but=()):
        """Whether a point stands at least `least` cells, east or north, from every room placed but `but`."""
        return all(self.apart(at, other) >= least - EPS for m, other in self.point.items() if m not in but)

    # --- Rooms Pandora places -------------------------------------------------------------------------------

    def place_direct(self, direct):
        self.pending = [m for m in self.members if not self.direct(m)]
        for m in self.pending:
            pair = self.pairs.get(m)
            self.reason[m] = self.outside.get(m) or 'no Pandora room' if pair is None else 'matched at %s only (pd %s)' % (pair.get('conf'), pair.get('pd'))
        holders = collections.defaultdict(list)
        for m in direct:
            holders[self.pairs[m]['pd']].append(m)
        spots = {}
        for pd_id in sorted(holders):
            # A room MMapper split: the one that is not the split keeps Pandora's place, the lowest id first.
            ids = sorted(holders[pd_id], key=lambda m: (self.pairs[m].get('method') == 'split', m))
            first = ids[0]
            x, y, s, lift = self.cell(self.pairs[first]['pd_at'])
            if (x, y, s) in spots:
                # Two rooms Pandora draws on one spot and storey: the first keeps it.
                for m in ids:
                    self.pending.append(m)
                    self.reason[m] = "Pandora draws it where %s stands (pd %s)" % (self.mm[spots[(x, y, s)]]['name'], pd_id)
                continue
            spots[(x, y, s)] = first
            self.point[first] = (x, y, s)
            self.elevation[first] = lift
            self.how[first] = {'by': 'pandora', 'pd': pd_id, 'evidence': 'pandora:%s:%s' % (SOURCE, pd_id)}
            for m in ids[1:]:
                self.pending.append(m)
                self.reason[m] = 'split'
                self.first_of[m] = first
        self.pending.sort()

    def kind(self, a, d, b, at=None):
        """An exit between two rooms placed, judged by where they stand: beside (a compass exit to a room within
        LONG cells on its storey), stacked (a way up or down to the room over or under it, in its cell), ramp (a way up
        or down to a room beside it on its storey that stands higher or lower by its elevation), slanted (a way up or
        down to a room of the next storey within LONG cells of the one over or under it), else long."""
        at = at or self.point
        (ax, ay, a_s), (bx, by, b_s) = at[a], at[b]
        cells = math.hypot(bx - ax, by - ay)
        if d in STEP:
            return 'beside' if a_s == b_s and cells <= LONG + EPS else 'long'
        if centre_cell(ax, ay) == centre_cell(bx, by) and b_s - a_s == RISE[d]:
            return 'stacked'
        if a_s == b_s and cells <= LONG + EPS and (self.elevation[b] - self.elevation[a]) * RISE[d] > EPS:
            return 'ramp'
        if b_s - a_s == RISE[d] and cells <= LONG + EPS:
            return 'slanted'
        return 'long'

    # --- Columns: a stair a storey a room ----------------------------------------------------------------------

    def column(self, start, d, end):
        """Step 6 of the head: the rooms from `start` by the exit `d` as far as `end`, each a storey over (under)
        the one before, in `start`'s column. The rooms placed, in order."""
        if start not in self.point or d not in RISE:
            raise SystemExit('place.columns: %s is not placed by Pandora, or %r is no way up or down' % (self.mm[start]['name'], d))
        x, y, s = self.point[start]
        chain, room = [], start
        while room != end:
            ahead = [t for t in self.mm[room]['exs'].get(d, []) if t in self.inside and t != room]
            if len(ahead) != 1 or ahead[0] in chain or len(chain) > len(self.members):
                raise SystemExit('place.columns: no single way %s from %s towards %s' % (SIDE[d], self.mm[room]['name'], self.mm[end]['name']))
            room = ahead[0]
            chain.append(room)
        # Each room over (under) the one before where that cell is free, else a cell aside: the way with the fewest
        # leans (lean_path()). Only where there is none, the column Pandora draws most of the rooms in (a pair of
        # any confidence: which room is which does not matter for the column), and the step into it is long.
        storeys = [s + RISE[d] * (index + 1) for index in range(len(chain))]
        cells = self.lean_path((x, y), storeys, chain)
        where = None
        if cells is None:
            drawn = self.modal([tuple(self.cell(self.pairs[m]['pd_at'])[:2]) for m in chain if m in self.pairs])
            if drawn is None or not all(self.clear((drawn[0], drawn[1], storey), but=chain) for storey in storeys):
                raise SystemExit('place.columns: no way up the column of %s, leaning or not, and the one Pandora draws is not free on every storey' % self.mm[start]['name'])
            cells = [drawn] * len(chain)
            where = 'in the column Pandora draws the stair in (rooms stand in the column of %s)' % self.mm[start]['name']
        over = {'u': 'over', 'd': 'under'}[d]
        for before, room, cell, storey, last in zip([start] + chain, chain, cells, storeys, [(x, y)] + cells):
            self.point[room] = (cell[0], cell[1], storey)
            self.elevation[room] = 0.0
            pair = self.pairs.get(room)
            if where is None and cell != last:
                side = [side for side, step in STEP.items() if (last[0] + step[0], last[1] + step[1]) == cell][0]
                # What stands in its way: the first room in the column it leaves, from this storey on.
                taken = []
                for further in storeys[storeys.index(storey):]:
                    taken = sorted(m for m, at in self.point.items() if m not in chain and self.apart((last[0], last[1], further), at) < 1 - EPS)
                    if taken:
                        break
                text = 'a storey %s %%s and a cell %s: the stair leans, %s standing in its column%s' % (
                    over, SIDE[side], self.mm[taken[0]]['name'] if taken else 'a room',
                    '' if not taken or further == storey else ' %d storeys on' % abs(further - storey))
                self.leans.append({'room': room, 'from': before, 'side': side, 'storey': storey, 'taken_by': taken[0] if taken else None})
            else:
                text = 'a storey %s %%s, %s' % (over, where or 'in its column')
            self.how[room] = {'by': 'column', 'near': before, 'code': d, 'pd': pair.get('pd') if pair else None,
                              'text': text, 'why': 'a room of the column the area says (place.columns)'}
            if room in self.pending:
                self.pending.remove(room)
        return chain

    def lean_path(self, base, storeys, chain, reach=2):
        """The cells a column's rooms stand in, one for each of `storeys`, from the cell `base` its first room stands
        over: each room in the cell of the one before, or a cell north, south, east or west of it where that one is
        taken (a stair that leans, kind() `slanted`: never on the diagonal, which the client's stair has no side
        for). Of the ways that are free on every storey, within `reach` cells of `base`: the fewest leans, then the
        longest run without one, then the least way from `base` at the end, then west, north, east, south at the
        first lean that differs. None where there is none."""
        sides = [STEP[side] for side in 'wnes']
        free = lambda cell, storey: self.clear((cell[0], cell[1], storey), but=chain)
        near = [(base[0] + dx, base[1] + dy) for dx in range(-reach, reach + 1) for dy in range(-reach, reach + 1)]
        # least[index][cell]: the fewest leans from the room `index` standing in `cell` to the top.
        least = [dict() for _ in storeys]
        for index in range(len(storeys) - 1, -1, -1):
            for cell in near:
                if not free(cell, storeys[index]):
                    continue
                if index == len(storeys) - 1:
                    least[index][cell] = 0
                    continue
                ahead = [least[index + 1][cell]] if cell in least[index + 1] else []
                ahead += [least[index + 1][(cell[0] + dx, cell[1] + dy)] + 1 for dx, dy in sides if (cell[0] + dx, cell[1] + dy) in least[index + 1]]
                if ahead:
                    least[index][cell] = min(ahead)
        starts = [(least[0][cell] + (cell != base), order, cell) for order, cell in enumerate([base] + [(base[0] + dx, base[1] + dy) for dx, dy in sides]) if cell in least[0]]
        if not starts:
            return None
        fewest = min(leans for leans, _, _ in starts)
        best = None

        def walk(index, cell, path, leans):
            nonlocal best
            if index == len(storeys) - 1:
                run = longest = 0
                for before, here in zip([base] + path, path):
                    run = run + 1 if before == here else 1
                    longest = max(longest, run)
                order = tuple(([(0, 0)] + sides).index((here[0] - before[0], here[1] - before[1])) for before, here in zip([base] + path, path))
                key = (-longest, abs(cell[0] - base[0]) + abs(cell[1] - base[1]), order)
                if best is None or key < best[0]:
                    best = (key, list(path))
                return
            for step in [(0, 0)] + sides:
                ahead = (cell[0] + step[0], cell[1] + step[1])
                cost = leans + (step != (0, 0))
                if ahead in least[index + 1] and cost + least[index + 1][ahead] == fewest:
                    walk(index + 1, ahead, path + [ahead], cost)

        for leans, _, cell in starts:
            if leans == fewest:
                walk(0, cell, [cell], cell != base)
        return best[1] if best else None
    # --- The lines the game draws ---------------------------------------------------------------------------

    def drawn(self, a, d):
        """Whether the exit is one the game draws a line for at all (ExitLines.jumps_of()): an exit, not a random
        or a special one; the client reads every exit of MMapper's file as an EXIT but one flagged NO_EXIT
        (MapCatalogue.finish_exit()). (Mazes, which it leaves out too, are not told here: a line counted there is
        one too many.)"""
        flags = self.mm[a].get('xf', {}).get(d) or ()
        return 'RANDOM' not in flags and 'SPECIAL' not in flags and exit_rule.is_exit(flags)

    def jump(self, a, d, b):
        """Whether the exit's two rooms do not touch as the game asks it (ExitLines.jump()), judged by the rooms'
        rectangles: a compass exit anywhere but to the room across that side of the room, on its storey
        (stands_across()); a way up or down anywhere but to the next storey at most a cell aside, counted between
        the cells the rectangles' centres stand in, or to a room of the same storey at most STEP_REACH cells aside.
        Until 2026-10-02 the game drew a line for every jump."""
        if self.frame.get(a) != self.frame.get(b):
            return False            # a crossing into or out of the nested space: its own door, no line
        a_s, b_s = self.point[a][2], self.point[b][2]
        if d in STEP:
            return a_s != b_s or not stands_across(self.rect[a], self.rect[b], d)
        ca, cb = centre_cell(*self.rect[a][:2]), centre_cell(*self.rect[b][:2])
        aside = max(abs(cb[0] - ca[0]), abs(cb[1] - ca[1]))
        if b_s - a_s == RISE[d] and aside <= 1:
            return False
        return not (b_s == a_s and aside <= STEP_REACH)

    def stub(self, a, d, b):
        """Whether the exit is a jump the game draws no line for (FarWays.stub()): its two rooms stand on two storeys
        of the space, and the room shows its own stair, shaft or doorway and says in words where it leads."""
        return self.point[a][2] != self.point[b][2] and self.jump(a, d, b)

    def line(self, a, d, b):
        """Whether the game draws the exit as a line or an arrow (FarWays.line()): a jump that is no stub."""
        return self.point[a][2] == self.point[b][2] and self.jump(a, d, b)

    def jumps(self):
        """Every exit inside whose two rooms do not touch: (from, direction, to). What stretch(), pull() and nest()
        work to close."""
        return [(a, d, b) for a, d, b in self.ways if self.drawn(a, d) and self.jump(a, d, b)]

    def lines(self):
        """Every exit inside that the game draws as a line: (from, direction, to)."""
        return [(a, d, b) for a, d, b in self.ways if self.drawn(a, d) and self.line(a, d, b)]

    def stubs(self):
        """Every exit inside that the game draws as a stair or a doorway and no line: (from, direction, to)."""
        return [(a, d, b) for a, d, b in self.ways if self.drawn(a, d) and self.stub(a, d, b)]

    def passage(self, m):
        """How much a room is a way from one place to another: 2 by its name, 1 by its terrain, else 0; and 0
        for a room with a way up or down, whose stairwell stands where the room's middle is (RoomLayout) and
        would no longer meet the room over or under it."""
        room = self.mm[m]
        if any(d in RISE and targets for d, targets in room['exs'].items()):
            return 0
        return 2 if PASSAGE.search(room.get('name', '')) else 1 if room.get('terrain') in PASSAGE_TERRAIN else 0

    def free(self, rect, storey, but=()):
        """Whether a rectangle on a storey overlaps no room's but those of `but`."""
        west, east, south, north = rect[0] - rect[2] / 2, rect[0] + rect[2] / 2, rect[1] - rect[3] / 2, rect[1] + rect[3] / 2
        for m, (x, y, w, h) in self.rect.items():
            if m in but or self.point[m][2] != storey or m in self.frame:
                continue
            if min(east, x + w / 2) - max(west, x - w / 2) > EPS and min(north, y + h / 2) - max(south, y - h / 2) > EPS:
                return False
        return True

    def stretch(self):
        """Step 6 of the head (`place.lines: "none"`): a level compass exit between two rooms of one storey that
        stand in line with nothing between them is closed by making the room longer along it, so that a tunnel
        three cells long is a room three cells long and not a line across two empty cells. The room that is a
        passage stretches (by its name before its terrain); two alike meet half way; a room that is neither is
        left. A stretch that leaves as many lines as before (a stair of the room no longer under its way up) or
        that would stand in another room is not made."""
        if self.stretch_any:
            self.met = self.meet_exits()
            self.bent = self.bend_exits()
            return
        seen = set()
        for a, d, b in list(self.ways):
            pair = frozenset((a, b))
            if d not in STEP or pair in seen or not self.drawn(a, d) or not self.jump(a, d, b):
                continue
            seen.add(pair)
            before = len(self.jumps())
            for plan in self.stretch_plans(a, d, b):
                old = {m: self.rect[m] for m in plan}
                self.rect.update({m: rect for m, (rect, _) in plan.items()})
                if len(self.jumps()) < before:
                    for m, (rect, by) in plan.items():
                        self.stretched.setdefault(m, []).append({'by': by, 'side': d if m == a else BACK[d], 'to': b if m == a else a})
                    break
                self.rect.update(old)

    def stretch_plans(self, a, d, b):
        """The ways to close the gap between `a` and the room `b` its exit `d` leads to: each {room: (its new
        rectangle, the cells it grew)}; none where the two are not in line on one level."""
        if self.point[a][2] != self.point[b][2] or abs(self.elevation[a] - self.elevation[b]) > EPS:
            return []
        axis, sign = (0, STEP[d][0]) if d in 'ew' else (1, STEP[d][1])
        ra, rb = self.rect[a], self.rect[b]
        gap = ((rb[axis] - sign * rb[2 + axis] / 2) - (ra[axis] + sign * ra[2 + axis] / 2)) * sign
        other = 1 - axis
        along = min(ra[other] + ra[2 + other] / 2, rb[other] + rb[2 + other] / 2) - max(ra[other] - ra[2 + other] / 2, rb[other] - rb[2 + other] / 2)
        if gap <= EPS or along < min(BESIDE_OVERLAP, min(ra[2 + other], rb[2 + other]) * 0.5) - 0.0001:
            return []
        pa, pb = self.passage(a), self.passage(b)
        shares = []
        if pa and pa == pb:
            shares.append((gap / 2, gap / 2))
        if pa and pa >= pb:
            shares.append((gap, 0.0))
        if pb:
            shares.append((0.0, gap))
        if pa and pa < pb:
            shares.append((gap, 0.0))
        plans = []
        for grow_a, grow_b in shares:
            plan = {}
            for m, grow, way in ((a, grow_a, sign), (b, grow_b, -sign)):
                if grow <= EPS:
                    continue
                rect = list(self.rect[m])
                rect[axis] += way * grow / 2
                rect[2 + axis] += grow
                if rect[2 + axis] > min(MAX_SIZE, self.stretch_max) + EPS or not self.free(rect, self.point[m][2], (a, b)):
                    plan = None
                    break
                plan[m] = (tuple(rect), grow)
            if plan:
                plans.append(plan)
        return plans

    def pull(self):
        """Step 7 of the head (`place.lines: "none"`): a way up or down that is still a line, one of whose ends is
        the END of a passage (a room with one compass exit inside, into a room across that side), is closed by
        moving that end along the passage until it stands over or under the other (at most a cell aside), where
        the cells on the way are free, and making the passage as much longer: the rooms of the passage in line
        behind it, each a passage with no other exit, grow and shift in turn, none past `place.stretch_max` cells.
        Not made where it leaves as many lines as before."""
        for a, d, b in list(self.ways):
            if d not in RISE or not self.drawn(a, d) or not self.jump(a, d, b):
                continue
            before = len(self.jumps())
            done = False
            for mover, other, rise in ((a, b, -RISE[d]), (b, a, RISE[d])):
                for plan in self.pull_plans(mover, other, rise):
                    old_rect, old_point = dict(self.rect), dict(self.point)
                    for m, (rect, _) in plan['rooms'].items():
                        self.rect[m] = rect
                        self.point[m] = (rect[0], rect[1], self.point[m][2])
                    if len(self.jumps()) < before and not self.clashes():
                        self.pulled[mover] = {'by': plan['by'], 'side': plan['side'], 'to': other}
                        for m, (rect, grew) in plan['rooms'].items():
                            if m != mover:
                                self.stretched.setdefault(m, []).append({'by': grew, 'side': plan['side'], 'to': plan['next'][m]})
                        done = True
                        break
                    self.rect, self.point = old_rect, old_point
                if done:
                    break

    def pull_plans(self, mover, other, rise):
        """The ways to move `mover`, the end of a passage, along it to stand `rise` storeys from `other` and at
        most a cell aside: each {'by': cells, 'side': the way it moves, 'rooms': {room: (rectangle, cells grown)},
        'next': {passage room: the room it then meets}}, the shortest move first."""
        if self.point[mover][2] - self.point[other][2] != rise or abs(self.rect[mover][2] - 1) > EPS or abs(self.rect[mover][3] - 1) > EPS:
            return []
        inside = [(n, d) for n, d in self.links[mover] if d in STEP]
        if len({n for n, _ in inside}) != 1:
            return []
        first = inside[0][0]
        sides = [d for d in STEP if stands_across(self.rect[mover], self.rect[first], d)]
        if len(sides) != 1:
            return []
        back, side = sides[0], BACK[sides[0]]         # the passage lies `back` of the mover, which moves `side`
        axis, sign = (0, STEP[side][0]) if side in 'ew' else (1, STEP[side][1])
        # The passage: the rooms in line behind the mover, each a passage; all but the last with no other exit.
        chain, m, front = [], first, mover
        while self.passage(m) and abs(self.rect[m][2 + (1 - axis)] - 1) < EPS and abs(self.rect[m][1 - axis] - self.rect[mover][1 - axis]) < EPS:
            chain.append(m)
            others = {n for n, _ in self.links[m] if n != front}
            behind = [n for n in others if stands_across(self.rect[m], self.rect[n], back)]
            if len(others) != 1 or len(behind) != 1:
                break
            front, m = m, behind[0]
        if not chain:
            return []
        cap = min(MAX_SIZE, self.stretch_max)
        target = centre_cell(*self.rect[other][:2])
        plans = []
        for k in range(1, int((cap - 1) * len(chain)) + 1):
            rect = list(self.rect[mover])
            rect[axis] += sign * k
            cell = centre_cell(rect[0], rect[1])
            if max(abs(cell[0] - target[0]), abs(cell[1] - target[1])) > 1:
                continue
            sweep = list(rect)
            sweep[axis] -= sign * (k - 1) / 2
            sweep[2 + axis] += k - 1
            if not self.free(sweep, self.point[mover][2], (mover,)):
                break
            rooms, nxt, left, ahead = {mover: (tuple(rect), 0.0)}, {}, float(k), mover
            for index, m in enumerate(chain):
                # Every room but the last one that grows is carried along by what the ones behind it grow.
                room = list(self.rect[m])
                grow = min(left, cap - room[2 + axis])
                last = index == len(chain) - 1 or left - grow <= EPS
                shift = left - grow
                if shift > EPS and (last or {n for n, _ in self.links[m]} - {chain[index + 1], ahead}):
                    rooms = None
                    break
                room[axis] += sign * (shift + grow / 2)
                room[2 + axis] += grow
                rooms[m] = (tuple(room), grow)
                nxt[m] = ahead
                left, ahead = shift, m
                if left <= EPS:
                    break
            if rooms and left <= EPS:
                plans.append({'by': k, 'side': side, 'rooms': rooms, 'next': nxt})
        return plans

    def nest(self):
        """Step 8 of the head (`place.lines: "none"`): the rooms still joined to the rest by lines only (a loop
        Pandora draws away from the cave because it does not fit there, whose ends cannot both stand at their
        doors) become a space of their own inside the area's, where Pandora draws them. Its doors are then
        crossings between two frames, each with its own door, and no lines. One such part at most, and only one whose
        doors are all ways up or down: otherwise none is made and the lines stay, for the area to decide."""
        cut = {frozenset((a, b)) for a, d, b in self.jumps()}
        if not cut:
            return
        part = {}
        for start in self.members:
            if start in part:
                continue
            part[start] = start
            stack = [start]
            while stack:
                a = stack.pop()
                for b, _ in self.links[a]:
                    if b not in part and frozenset((a, b)) not in cut:
                        part[b] = start
                        stack.append(b)
        sizes = collections.Counter(part.values())
        body = part[self.entrance] if self.entrance is not None else min(sizes, key=lambda name: (-sizes[name], name))
        others = sorted(set(part.values()) - {body})
        if not others:
            return
        if self.no_inside:
            self.nest_refused = 'the area says none (place.inside): %s joined to the rest by ways that are no step stay in the frame, each such way a stair or a doorway' % (
                ', '.join('%d rooms round %s' % (sizes[name], self.mm[name]['name']) for name in others[:6]) + (', ...' if len(others) > 6 else ''))
            return
        if len(others) > 1:
            self.nest_refused = '%d parts are joined to the rest by ways that are no step only (%s): one space inside another at most' % (
                len(others), ', '.join('%d rooms round %s' % (sizes[name], self.mm[name]['name']) for name in others[:6]) + (', ...' if len(others) > 6 else ''))
            return
        rooms = [m for m in self.members if part[m] == others[0]]
        # Only behind stairs: a way up or down into another frame is what every way down into a cave is; a level
        # door would become a cut where one walks (the user at Rivendell, 2026: "a jump at each door").
        level = sorted('%s %s to %s' % (self.mm[a]['name'], SIDE[d], self.mm[b]['name']) for a, d, b in self.ways
                       if d in STEP and (part[a] == others[0]) != (part[b] == others[0]))
        if level:
            self.nest_refused = 'the %d rooms round %s hang on a level door (%s), which a space inside would make a cut' % (
                len(rooms), self.mm[others[0]]['name'], level[0])
            return
        # The door it is entered by: a way both ways, from the room nearest the entrance.
        far, queue = {self.entrance: 0} if self.entrance is not None else {}, [self.entrance] if self.entrance is not None else []
        while queue:
            m = queue.pop(0)
            for n, _ in self.links[m]:
                if n not in far:
                    far[n] = far[m] + 1
                    queue.append(n)
        doors = sorted(((far.get(a, 1 << 30), a, d, b) for a, d, b in self.ways
                        if part[a] == body and part[b] == others[0] and (b, BACK[d], a) in self.ways))
        if not doors:
            self.nest_refused = 'the %d rooms round %s have no way both ways into the rest' % (len(rooms), self.mm[others[0]]['name'])
            return
        _, a, d, b = doors[0]
        self.nested = {'rooms': rooms, 'door': (a, d, b)}
        self.frame = {m: 'nested' for m in rooms}

    # --- Pieces Pandora draws away from their door ----------------------------------------------------------

    def move_pieces(self):
        """Step 3 of the head: the parts joined to the entrance's part by long exits only stand beside their door."""
        long_ways = [(a, d, b) for a, d, b in self.ways
                     if a in self.point and b in self.point and self.kind(a, d, b) == 'long']
        cut = {frozenset((a, b)) for a, d, b in long_ways}
        part = {}
        for start in self.members:
            if start in part:
                continue
            part[start] = start
            stack = [start]
            while stack:
                a = stack.pop()
                for b, _ in self.links[a]:
                    if b not in part and frozenset((a, b)) not in cut:
                        part[b] = start
                        stack.append(b)
        sizes = collections.Counter(part.values())
        body = part[self.entrance] if self.entrance is not None else min(sizes, key=lambda p: (-sizes[p], p))
        settled = {m for m in self.members if part[m] == body}
        waiting = sorted(set(part.values()) - {body})
        moved = True
        while moved and waiting:
            moved = False
            for name in list(waiting):
                rooms = [m for m in self.members if part[m] == name]
                # The door: the first long exit from a room already settled into this part.
                doors = sorted((a, d, b) for a, d, b in long_ways if a in settled and part[b] == name)
                doors += sorted((b, BACK[d], a) for a, d, b in long_ways if b in settled and part[a] == name
                                and (b, BACK[d], a) not in doors)
                if not doors:
                    continue
                waiting.remove(name)
                moved = True
                a, d, b = doors[0]
                ax, ay, a_s = self.point[a]
                want = (ax, ay, a_s + RISE[d]) if d in RISE else (ax + STEP[d][0], ay + STEP[d][1], a_s)
                shift = tuple(want[i] - self.point[b][i] for i in range(3))
                row = {'rooms': rooms, 'door': (a, d, b), 'shift': shift, 'moved': False, 'why': ''}
                placed = [m for m in rooms if m in self.point]
                there = {m: tuple(self.point[m][i] + shift[i] for i in range(3)) for m in placed}
                blocked = [(m, other) for m in placed for other in sorted(settled)
                           if other in self.point and self.apart(there[m], self.point[other]) < 1 - EPS]
                if self.pieces_max is not None and len(rooms) > self.pieces_max:
                    row['why'] = "more than %d rooms: a floor of its own, which keeps Pandora's depth (place.pieces_max)" % self.pieces_max
                elif blocked:
                    row['why'] = '%s would stand in %s' % (self.mm[blocked[0][0]]['name'], self.mm[blocked[0][1]]['name'])
                    # With `place.lines: "none"`: the piece moves without the rooms that would stand in others and
                    # without those they cut off from its door; they stay where Pandora draws them (nest()).
                    stay = {m for m, _ in blocked}
                    if self.no_lines and b not in stay:
                        going, stack = {b}, [b]
                        while stack:
                            m = stack.pop()
                            for other, _ in self.links[m]:
                                if other in rooms and other not in going and other not in stay and other != a:
                                    going.add(other)
                                    stack.append(other)
                        self.point.update({m: at for m, at in there.items() if m in going})
                        row.update({'moved': True, 'rooms': [m for m in rooms if m in going], 'left': [m for m in rooms if m not in going],
                                    'why': 'without %d rooms: %s' % (len(rooms) - len(going), row['why'])})
                else:
                    self.point.update(there)
                    row['moved'] = True
                self.pieces.append(row)
                settled |= set(rooms)
                # The rooms hanging on a room left behind are found from where it stays.

    def move_part(self, a, d, b, by, why, only=None, height=None):
        """A move the area says (`place.moves`): the rooms behind the exit `d` from `a` to `b`, the part that is cut
        off when that exit is, moved as a whole by `by` cells and storeys. Where MUME grew rooms since 2015 for
        which Pandora's drawing has no room, MMapper made room by drawing an exit longer; this does the same.
        `only` (the row's `rooms`): the rooms moved, said outright, where the part behind the exit is joined to the
        rest another way or only its first rooms are meant; `b` is one of them and `a` is not. `height` "kept" (the
        row's `height`): the rooms stand as high as they stood, so each storey moved is taken from their
        `elevation` (as 7 writes a level part on its neighbours' storey); only for rooms Pandora places."""
        if (b, d) not in self.links[a]:
            raise SystemExit('place.moves: no exit %s from %s to %s inside the area' % (d, self.mm[a]['name'], self.mm[b]['name']))
        if only is not None:
            rooms = set(only)
            if b not in rooms or a in rooms or not rooms <= self.inside:
                raise SystemExit("place.moves: `rooms` behind %s, %s must hold the room the exit leads to, not the room it leaves, and only the space's rooms"
                                 % (self.mm[a]['name'], d))
        else:
            rooms, stack = {b}, [b]
            while stack:
                m = stack.pop()
                for other, _ in self.links[m]:
                    if other not in rooms and {m, other} != {a, b}:
                        rooms.add(other)
                        stack.append(other)
        if a in rooms:
            raise SystemExit('place.moves: the rooms behind %s, %s are joined to the rest another way' % (self.mm[a]['name'], d))
        if height == 'kept':
            lost = [m for m in rooms if m not in self.point]
            if lost:
                raise SystemExit('place.moves: `height` "kept" behind %s, %s moves a room Pandora does not place (%s)'
                                 % (self.mm[a]['name'], d, self.mm[lost[0]]['name']))
            for m in rooms:
                self.elevation[m] -= by[2] * self.storey_height()
        elif height is not None:
            raise SystemExit('place.moves: `height` is "kept" or not said')
        for m in rooms:
            if m in self.point:
                self.point[m] = tuple(self.point[m][i] + by[i] for i in range(3))
            elif b not in self.point:
                # The room behind the exit is itself derived from its neighbours: moved once it is placed. (Behind a
                # room Pandora places, the derived rooms are derived from where the move put it.)
                self.late.append((m, tuple(by)))
        self.pieces.append({'rooms': [m for m in self.members if m in rooms], 'door': (a, d, b), 'shift': tuple(by), 'moved': True,
                            'why': why, 'said': True})

    # --- Rooms derived from their neighbours ----------------------------------------------------------------

    def interpolate(self):
        waiting = list(self.pending)
        while waiting:
            # The room with the most neighbours placed goes first.
            waiting.sort(key=lambda m: (-sum(1 for n, _ in self.links[m] if n in self.point), m))
            room = waiting.pop(0)
            near = sorted({n for n, _ in self.links[room] if n in self.point},
                          key=lambda n: (self.how[n]['by'] != 'pandora', n))
            split = self.reason[room] == 'split'
            if split and self.first_of.get(room) in self.point:
                near = [self.first_of[room]] + [n for n in near if n != self.first_of[room]]
            found = None if split else self.along(room, near) or self.aslant(room, near)
            if found is None:
                found = self.by_offset(room, near)
            if found is None:
                # Joined to nothing placed: MMapper's own cell, or the free one nearest it.
                found = (self.nearest((self.mm[room]['x'], self.mm[room]['y'], self.mm[room]['z'] - self.ground)),
                         'none', "at MMapper's cell, joined to no room placed", None)
            at, code, text, by = found
            self.point[room] = at
            self.elevation[room] = 0.0
            pair = self.pairs.get(room)
            self.how[room] = {'by': 'split' if split else 'interpolated', 'near': by, 'code': code, 'text': text,
                              'why': self.reason[room], 'pd': pair.get('pd') if pair else None}

    def along(self, room, near):
        for reach, least, text in ((1.0, 1.0, 'a cell %s of %s'), (0.5, 0.5, 'half a cell %s of %s, cut in between its neighbours')):
            for n in near:
                # The directions that lead from the room to the neighbour: an exit both rooms say (the room's own
                # and the neighbour's way back) before one only one of them says. A twisted exit (a tunnel whose
                # way east leads to the room west of it) says the room stands where its true exit says it does not.
                ways = [d for other, d in self.links[room] if other == n]
                for d in sorted(set(ways), key=lambda d: (-ways.count(d), ways.index(d))):
                    side = BACK[d]          # from the neighbour to the room
                    x, y, s = self.point[n]
                    if side in RISE:
                        if reach < 1:
                            continue
                        at = (x, y, s + RISE[side])
                    else:
                        at = (x + STEP[side][0] * reach, y + STEP[side][1] * reach, s)
                    if self.clear(at, least):
                        return at, side, text % ({'u': 'over', 'd': 'under'}.get(side, SIDE[side]), '%s'), n
        return None

    def aslant(self, room, near):
        """A room joined to a neighbour by a way up or down whose cell over or under it is taken: the next storey
        all the same, a cell aside, the side MMapper draws it on first. The way is then slanted (kind())."""
        a = self.mm[room]
        for n in near:
            rise = [RISE[BACK[d]] for other, d in self.links[room] if other == n and d in RISE]
            if not rise:
                continue
            b, (x, y, s) = self.mm[n], self.point[n]
            sides = sorted(STEP, key=lambda d: (-(STEP[d][0] * (a['x'] - b['x']) + STEP[d][1] * (a['y'] - b['y'])), d))
            for side in sides:
                at = (x + STEP[side][0], y + STEP[side][1], s + rise[0])
                if self.clear(at):
                    return at, side, 'a storey %s %%s and a cell %s, the cell %s it being taken' % (
                        ('over', SIDE[side], 'over') if rise[0] > 0 else ('under', SIDE[side], 'under')), n
        return None

    def by_offset(self, room, near):
        a = self.mm[room]
        for n in near:
            b, (x, y, s) = self.mm[n], self.point[n]
            at = (x + a['x'] - b['x'], y + a['y'] - b['y'], s + a['z'] - b['z'])
            if self.clear(at):
                return at, 'mm', "MMapper's offset (%d, %d, %d) from %%s" % (a['x'] - b['x'], a['y'] - b['y'], a['z'] - b['z']), n
        for n in near:
            b, (x, y, s) = self.mm[n], self.point[n]
            return (self.nearest((x + a['x'] - b['x'], y + a['y'] - b['y'], s + a['z'] - b['z'])), 'free',
                    "the free cell nearest MMapper's offset from %s", n)
        return None

    def nearest(self, wanted):
        for radius in range(0, 64):
            for dy in range(-radius, radius + 1):
                for dx in range(-radius, radius + 1):
                    if max(abs(dx), abs(dy)) != radius:
                        continue
                    at = (float(round(wanted[0]) + dx), float(round(wanted[1]) + dy), wanted[2])
                    if self.clear(at):
                        return at
        return wanted

    # --- Ways along the ground: a slope is not a shaft ----------------------------------------------------------

    def run_along(self, a, d, b, bearing=None, rise=None, only=None, why=''):
        """Step 14 of the head (`place.runs`): the way `d` from `a` to `b` runs along the ground. `b` is written on
        `a`'s storey, a cell from it on the side `bearing`, and the rooms that go with it move as a whole, their
        heights kept in `elevation`. The row as applied."""
        if d not in RISE or (b, d) not in self.links[a]:
            raise SystemExit('place.runs: no way %s from %s to %s inside the area' % (d, self.mm[a]['name'], self.mm[b]['name']))
        if only is not None:
            part = set(only)
            if b not in part or a in part or not part <= self.inside:
                raise SystemExit("place.runs: `rooms` behind %s, %s must hold the room the way leads to, not the room it leaves, and only the space's rooms"
                                 % (self.mm[a]['name'], d))
        else:
            part, stack = {b}, [b]
            while stack:
                m = stack.pop()
                for other, _ in self.links[m]:
                    if other not in part and {m, other} != {a, b}:
                        part.add(other)
                        stack.append(other)
            if a in part:
                raise SystemExit('place.runs: the rooms behind %s, %s are joined to the rest another way: say the `rooms` that go with %s'
                                 % (self.mm[a]['name'], d, self.mm[b]['name']))
        said = bearing is not None
        if not said:
            offset = (self.mm[b]['x'] - self.mm[a]['x'], self.mm[b]['y'] - self.mm[a]['y'])
            sides = [side for side in sorted(STEP) if STEP[side] == offset]
            if not sides:
                raise SystemExit("place.runs: %s, %s says no bearing, and MMapper's sheet does not draw %s beside it: say one"
                                 % (self.mm[a]['name'], d, self.mm[b]['name']))
            bearing = sides[0]
        if bearing not in STEP:
            raise SystemExit('place.runs: the bearing of %s, %s is n, e, s or w' % (self.mm[a]['name'], d))
        storey = self.storey_height()
        want = (self.point[a][0] + STEP[bearing][0], self.point[a][1] + STEP[bearing][1], self.point[a][2])
        shift = tuple(want[i] - self.point[b][i] for i in range(3))
        # The room the space is entered by keeps its place: where it goes with `b`, the rest moves the other way.
        behind = self.entrance not in part
        moved = part if behind else {m for m in self.members if m not in part}
        by = shift if behind else tuple(-v for v in shift)
        lift = 0.0
        if rise is not None:
            lift = RISE[d] * float(rise) - (self.height(b) - self.height(a))
        for m in moved:
            self.point[m] = tuple(self.point[m][i] + by[i] for i in range(3))
            self.elevation[m] += -by[2] * storey + (lift if behind else -lift)
        blocked = sorted((m, other) for m in moved for other in self.point
                         if other not in moved and self.apart(self.point[m], self.point[other]) < 1 - EPS)
        if blocked:
            raise SystemExit('place.runs: with %s %s of %s, %s would stand in %s: move it with a row of its own, or say other `rooms`'
                             % (self.mm[b]['name'], SIDE[bearing], self.mm[a]['name'], self.mm[blocked[0][0]]['name'], self.mm[blocked[0][1]]['name']))
        row = {'from': a, 'exit': d, 'to': b, 'bearing': bearing, 'bearing_by': 'the area' if said else "MMapper's sheet",
               'rooms': sorted(moved), 'behind': behind, 'by': by, 'why': why, **({'rise': float(rise)} if rise is not None else {})}
        for m in moved:
            self.run_by.setdefault(m, []).append(row)
        return row

    def one_storey(self):
        """Step 14, its end: where the runs left every room on one storey, that storey is numbered so that the
        largest `elevation` is the smallest; and no `elevation` may pass what the client holds one to."""
        storey = self.storey_height()
        if len({at[2] for at in self.point.values()}) == 1:
            heights = [self.height(m) for m in self.point]
            best = min(range(math.floor(min(heights) / storey) - 1, math.ceil(max(heights) / storey) + 2),
                       key=lambda s: (round(max(abs(h - s * storey) for h in heights), 6), abs(s), s))
            for m, (x, y, was) in list(self.point.items()):
                self.elevation[m] -= (best - was) * storey
                self.point[m] = (x, y, best)
        far = [m for m in self.point if abs(self.elevation[m]) > REACH + EPS]
        if far:
            raise SystemExit('place.runs: %s would stand %.1f off its storey, and the client holds an elevation to %.1f: '
                             'leave a way stacked, or say a smaller `rise`' % (self.mm[far[0]]['name'], self.elevation[far[0]], REACH))

    def ledge(self, a, d, b):
        """Whether the client can draw the way of a run as a ledge (MapElevation.Solver.find_pairs(), read_climbs()):
        (the lower room, the upper, the rise), or None. The two rooms of one storey side by side, by the cells their
        centres stand in; the lower room's own way up leading to the upper; no exit along the ground between them;
        the way neither random nor special; the rise one a ledge may have."""
        lower, upper = (a, b) if d == 'u' else (b, a)
        if self.point[lower][2] != self.point[upper][2] or self.frame.get(lower) != self.frame.get(upper):
            return None
        ca, cb = centre_cell(*self.rect[lower][:2]), centre_cell(*self.rect[upper][:2])
        if abs(ca[0] - cb[0]) + abs(ca[1] - cb[1]) != 1:
            return None
        if upper not in (self.mm[lower]['exs'].get('u') or ()) or not self.drawn(lower, 'u'):
            return None
        if any(other == upper and way in STEP for other, way in self.links[lower]):
            return None
        rise = self.elevation[upper] - self.elevation[lower]
        if not CLIMB_RISE[0] <= rise <= CLIMB_RISE[1]:
            return None
        return lower, upper, rise

    # --- Whole cells: rooms Pandora draws nearer than a cell stand a step apart -------------------------------

    def snap(self):
        """Step 13 of the head, its first half (`place.cells: "whole"`): a storey part (the rooms of one storey
        joined along the ground) that Pandora draws under a cell aside from the foot of its stair is stood over it.
        Pandora's own 3D view hides a room under the room over it, so a tower's top room, a hut's cellar or a pit is
        drawn half a cell off; the offset is no layout. The parts are taken outward from the one the space is entered
        by, which keeps its place; one moves where every stair between it and the parts already settled, to the next
        storey, is drawn the same way under a cell aside east and north, and where it then stands clear of the rooms
        of its storey. The rows of what was moved: {rooms, by, from, to}."""
        part = {}
        for start in self.members:
            if start in part or start not in self.point:
                continue
            part[start] = start
            stack = [start]
            while stack:
                a = stack.pop()
                for b, d in self.links[a]:
                    if d in STEP and b not in part and b in self.point and self.point[b][2] == self.point[a][2]:
                        part[b] = start
                        stack.append(b)
        rooms = collections.defaultdict(list)
        for m in self.members:
            if m in part:
                rooms[part[m]].append(m)
        body = part.get(self.entrance, part[self.members[0]] if self.members and self.members[0] in part else None)
        settled, queue, seen, rows = {body}, [body], {body}, []
        while queue:
            here = queue.pop(0)
            # The parts a way up or down joins to this one, in the order of the area's rooms.
            for m in rooms[here]:
                for other, d in self.links[m]:
                    if d in RISE and other in part and part[other] not in seen:
                        seen.add(part[other])
                        queue.append(part[other])
            if here == body:
                continue
            stairs = [(m, other, d) for m in rooms[here] for other, d in self.links[m]
                      if d in RISE and other in part and part[other] in settled and self.point[other][2] - self.point[m][2] == RISE[d]]
            offsets = {(round(self.point[other][0] - self.point[m][0], 6), round(self.point[other][1] - self.point[m][1], 6)) for m, other, d in stairs}
            settled.add(here)
            if len(offsets) != 1:
                continue
            by = next(iter(offsets))
            if max(abs(by[0]), abs(by[1])) <= EPS or abs(by[0]) >= 1 - EPS or abs(by[1]) >= 1 - EPS:
                continue
            there = {m: (self.point[m][0] + by[0], self.point[m][1] + by[1], self.point[m][2]) for m in rooms[here]}
            if not all(self.clear(at, but=rooms[here]) for at in there.values()):
                continue
            self.point.update(there)
            for m in rooms[here]:
                self.snap_by[m] = by
            m, other, d = stairs[0]
            rows.append({'rooms': sorted(rooms[here]), 'by': by, 'from': m, 'to': other})
        return rows

    def squeezed(self, at=None):
        """The pairs of rooms of one storey that stand nearer than a cell both east and north, which tile() would cut:
        [(a, b, axis)], the axis the line between them would be drawn across (tile(): the one they are further apart
        on; the axis of their compass exit where both are alike; north where they have none)."""
        at = at or self.point
        by_storey = collections.defaultdict(list)
        for m, point in at.items():
            by_storey[point[2]].append(m)
        found = []
        for ids in by_storey.values():
            ids.sort()
            for index, a in enumerate(ids):
                for b in ids[index + 1:]:
                    dx, dy = abs(at[a][0] - at[b][0]), abs(at[a][1] - at[b][1])
                    if dx >= 1 - EPS or dy >= 1 - EPS or (dx < EPS and dy < EPS):
                        continue
                    if abs(dx - dy) > EPS:
                        axis = 0 if dx > dy else 1
                    else:
                        joined = [d for other, d in self.links[a] if other == b and d in STEP]
                        axis = (0 if joined[0] in 'ew' else 1) if joined else 1
                    found.append((a, b, axis))
        return found

    def spread_axis(self, at, axis, first, sign=1):
        """Step 13 of the head, along one axis: the coordinates of `at` {room: point} mapped so that two rooms of a
        storey that stand in each other's way on it (nearer than a cell across it) are a cell apart where Pandora
        draws them nearer, and as far apart as Pandora draws them otherwise: {old coordinate: new}. With `sign` 1 the
        higher of two squeezed coordinates is pushed on (east, north), with -1 the lower one back (west, south). No
        coordinate moves the other way and none overtakes another; one that nothing pushes stays where it is, so that
        two rows Pandora draws half a cell apart with no room of one in the way of a room of the other become one
        row. `first`: the pairs tile() would cut across the other axis are left to that axis."""
        other = 1 - axis
        need = collections.defaultdict(list)                # the coordinate pushed -> (the one it is pushed from, how far)
        cut = {frozenset((a, b)): across for a, b, across in self.squeezed(at)}
        by_storey = collections.defaultdict(list)
        for m, point in at.items():
            by_storey[point[2]].append(m)
        for ids in by_storey.values():
            ids.sort()
            for index, a in enumerate(ids):
                for b in ids[index + 1:]:
                    far = abs(at[a][axis] - at[b][axis])
                    if abs(at[a][other] - at[b][other]) >= 1 - EPS or far <= EPS:
                        continue
                    if first and cut.get(frozenset((a, b)), axis) != axis:
                        continue
                    low, high = sorted((round(sign * at[a][axis], 6), round(sign * at[b][axis], 6)))
                    need[high].append((low, max(far, 1.0)))
        values = sorted({round(sign * point[axis], 6) for point in at.values()})
        mapped = {}
        for index, value in enumerate(values):
            new = value if index == 0 else max(value, mapped[values[index - 1]])
            for low, far in need.get(value, ()):
                new = max(new, mapped[low] + far)
            mapped[value] = new
        return {round(sign * value, 6): sign * new for value, new in mapped.items()}

    def spread(self):
        """Step 13 of the head (`place.cells: "whole"`): no room is cut under a cell. Where Pandora draws two rooms of
        a storey nearer than a cell (a hut half a cell wide between a landing and a stream), tile() would cut both
        down the middle. Instead the coordinates are spread, east and then north or north and then east, whichever
        leaves the smaller box: the squeezed room's coordinate is moved to a cell from the other's, and with it every
        coordinate that then stands in its way, on every storey alike, so that a room still stands over the room it
        stood over, a row stays a row, and no room changes its side of another. The squeezed room is pushed on or
        the other one back, whichever moves fewer rooms. The room the space is entered by keeps its place. The exits
        the spread opened are level gaps, which stretch() closes by making a room longer. The rows of what was moved,
        against the entrance: {axis, by, rooms}."""
        if not self.squeezed():
            return []
        pin = self.entrance if self.entrance in self.point else min(self.point)
        best = None
        for order in ((0, 1), (1, 0)):
            for signs in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
                at = dict(self.point)
                for turn, axis in enumerate(order):
                    mapped = self.spread_axis(at, axis, turn == 0, signs[axis])
                    at = {m: tuple(mapped[round(v, 6)] if i == axis else v for i, v in enumerate(point)) for m, point in at.items()}
                # The entrance keeps its place: the frame is moved back by what the spread moved it.
                back = tuple(self.point[pin][i] - at[pin][i] for i in range(2))
                at = {m: (point[0] + back[0], point[1] + back[1], point[2]) for m, point in at.items()}
                moved = sum(1 for m, point in at.items() if abs(point[0] - self.point[m][0]) > EPS or abs(point[1] - self.point[m][1]) > EPS)
                xs, ys = [point[0] for point in at.values()], [point[1] for point in at.values()]
                # The fewest rooms still squeezed, then the fewest moved, then the smallest box; east before north,
                # and pushed on before pushed back, where all are alike.
                key = (len(self.squeezed(at)), moved, (max(xs) - min(xs) + 1) * (max(ys) - min(ys) + 1), order, tuple(-v for v in signs))
                if best is None or key < best[0]:
                    best = (key, at)
        at = best[1]
        for m, point in at.items():
            if abs(point[0] - self.point[m][0]) > EPS or abs(point[1] - self.point[m][1]) > EPS:
                self.spread_by[m] = (round(point[0] - self.point[m][0], 6), round(point[1] - self.point[m][1], 6))
            self.point[m] = point
        rows = []
        for axis in (0, 1):
            for by in sorted({moved[axis] for moved in self.spread_by.values() if abs(moved[axis]) > EPS}):
                rows.append({'axis': axis, 'by': by, 'rooms': sorted(m for m, moved in self.spread_by.items() if abs(moved[axis] - by) < EPS)})
        return rows

    # --- Slopes: a passage that climbs along the ground ------------------------------------------------------------

    def storey_height(self):
        return STEPS * self.step

    def height(self, m, at=None):
        """A room's floor over the ground storey's, in world units: its storey and its elevation."""
        return (at or self.point)[m][2] * self.storey_height() + self.elevation[m]

    def shown(self, a, d, b, at):
        """Whether the client shows the exit `d` from `a` to `b` as a step, the rooms standing at the points `at`,
        as far as storeys decide it: a compass exit between two rooms of one storey (they can then be made to meet,
        meet_exits()); a way up or down to the next storey at most a cell aside, or to a room of its own storey at
        most STEP_REACH cells off (ExitLines.jump())."""
        (ax, ay, a_s), (bx, by, b_s) = at[a], at[b]
        if d in STEP:
            return a_s == b_s
        (ca, cb) = centre_cell(ax, ay), centre_cell(bx, by)
        aside = max(abs(ca[0] - cb[0]), abs(ca[1] - cb[1]))
        return (b_s - a_s == RISE[d] and aside <= 1) or (b_s == a_s and aside <= STEP_REACH)

    def settle_slopes(self):
        """Step 7 of the head: rooms written on the storey of the rooms they are joined to along the ground, their
        true height kept in `elevation`. The rows of what was moved."""
        storey = self.storey_height()
        pinned = {m for chain in self.columns for m in chain}
        touching = collections.defaultdict(list)        # room -> every exit it is an end of
        for way in self.ways:
            touching[way[0]].append(way)
            touching[way[2]].append(way)
        rows = []
        for _ in range(len(self.members)):
            by_storey = collections.defaultdict(list)
            for m, at in self.point.items():
                by_storey[at[2]].append(m)
            best, seen = None, set()
            for start in self.members:
                if start in seen or start in pinned:
                    continue
                # A level part: the rooms of one height joined along the ground, a step apart. It moves as a whole.
                part, stack = [start], [start]
                seen.add(start)
                while stack:
                    m = stack.pop()
                    for t, d in self.links[m]:
                        if (d in STEP and t not in seen and t not in pinned and self.point[t][2] == self.point[m][2]
                                and abs(self.height(t) - self.height(m)) < EPS and math.hypot(self.point[t][0] - self.point[m][0], self.point[t][1] - self.point[m][1]) <= LONG + EPS):
                            seen.add(t)
                            part.append(t)
                            stack.append(t)
                inside, was = set(part), self.point[start][2]
                ways = sorted({way for m in part for way in touching[m] if (way[0] in inside) != (way[2] in inside)})
                for to in (was - 1, was + 1):
                    lift = self.elevation[start] - (to - was) * storey
                    if abs(lift) > storey + EPS:
                        continue
                    there = Moved(self.point, {m: (self.point[m][0], self.point[m][1], to) for m in part})
                    gain = sum((self.shown(a, d, b, there) - self.shown(a, d, b, self.point)) * (COMPASS_WEIGHT if d in STEP else 1) for a, d, b in ways)
                    if gain <= 0:
                        continue
                    key = (-gain, len(part), abs(lift), min(part), to)
                    if best is not None and key >= best[0]:
                        continue
                    if any(self.apart(there[m], self.point[other]) < 1 - EPS for m in part for other in by_storey[to] if other not in inside):
                        continue
                    best = (key, part, was, to, lift, gain)
            if best is None:
                break
            _, part, was, to, lift, gain = best
            row = {'rooms': sorted(part), 'from': was, 'to': to, 'elevation': lift, 'gain': gain}
            for m in part:
                self.point[m] = (self.point[m][0], self.point[m][1], to)
                self.elevation[m] = lift
                self.sloped[m] = row
            rows.append(row)
        return rows

    # --- Meeting: rectangles stretched until an exit's two rooms touch ------------------------------------------

    @staticmethod
    def across(a, b, d):
        """Whether the box `b` [west, east, south, north] stands across the side `d` of the box `a` (stands_across())."""
        rect = lambda box: ((box[0] + box[1]) / 2, (box[2] + box[3]) / 2, box[1] - box[0], box[3] - box[2])
        return stands_across(rect(a), rect(b), d)

    def box(self, m):
        x, y, w, h = self.rect[m]
        return [x - w / 2, x + w / 2, y - h / 2, y + h / 2]

    def meet_exits(self):
        """Step 8 of the head: where a compass exit joins two rooms of one storey that do not stand across the side
        it names, their rectangles are stretched along the exit, or widened across it, until they do. The rows of
        what was met."""
        boxes = {m: self.box(m) for m in self.rect}
        by_storey = collections.defaultdict(list)
        for m in sorted(self.point):
            by_storey[self.point[m][2]].append(m)
        vertical = collections.defaultdict(list)
        for a, d, b in self.ways:
            if d in RISE:
                vertical[a].append((a, d, b))
                vertical[b].append((a, d, b))
        middle = lambda box: ((box[0] + box[1]) / 2, (box[2] + box[3]) / 2)

        def fits(new):
            """Why the rooms `new` {room: box} may not be what they are stretched to, '' where they may: none larger
            than a room may be, none into another room, and every way up or down of theirs shown as it was (a room
            stretched has its middle elsewhere, and a stair leads to the room whose middle is over or under it)."""
            for m, box in new.items():
                if m in self.fixed and any(abs(box[i] - boxes[m][i]) > EPS for i in range(4)):
                    return '%s, which the space is entered by, keeps its cell' % self.mm[m]['name']
                if box[1] - box[0] > MAX_SIZE + EPS or box[3] - box[2] > MAX_SIZE + EPS:
                    return 'a room would be longer than %d cells' % MAX_SIZE
                for other in by_storey[self.point[m][2]]:
                    against = new.get(other, boxes[other])
                    if other != m and min(box[1], against[1]) - max(box[0], against[0]) > EPS and min(box[3], against[3]) - max(box[2], against[2]) > EPS:
                        return '%s stands in the way' % self.mm[other if other not in new else m]['name']
            now = Moved(middles, {m: middle(box) + (self.point[m][2],) for m, box in new.items()})
            for m in new:
                for a, d, b in vertical[m]:
                    if (self.kind(a, d, b, middles) == 'stacked') != (self.kind(a, d, b, now) == 'stacked') or (self.shown(a, d, b, middles) and not self.shown(a, d, b, now)):
                        return 'the way %s from %s would no longer lead to the room over or under it' % (SIDE[d], self.mm[a]['name'])
            return ''

        rows = []
        middles = {m: middle(boxes[m]) + (self.point[m][2],) for m in self.point}
        for _ in range(4):
            waiting = []
            for a, d, b in self.ways:
                if d in STEP and self.point[a][2] == self.point[b][2] and not self.across(boxes[a], boxes[b], d):
                    waiting.append((round(max(abs(self.point[a][0] - self.point[b][0]), abs(self.point[a][1] - self.point[b][1])), 3), a, d, b))
            changed = False
            for _, a, d, b in sorted(waiting):
                one, two = boxes[a], boxes[b]
                if self.across(one, two, d):
                    continue
                axis = 0 if d in 'ew' else 1
                other, sign = 1 - axis, 1 if d in 'en' else -1
                low, high = 2 * axis, 2 * axis + 1
                gap = (two[low] - one[high]) if sign > 0 else (one[low] - two[high])
                if gap < -EPS:
                    continue            # it stands beside or behind the side the exit names: no stretch brings it across
                self.unmet[(a, d, b)] = ''
                gap = max(gap, 0.0)
                shared = min(one[2 * other + 1], two[2 * other + 1]) - max(one[2 * other], two[2 * other])
                need = min(BESIDE_OVERLAP, 0.5 * min(one[2 * other + 1] - one[2 * other], two[2 * other + 1] - two[2 * other]))
                along = [(gap / 2, gap / 2), (gap, 0.0), (0.0, gap)] if gap > EPS else [(0.0, 0.0)]
                across = [(0.0, 0.0)]
                if shared < need - 1e-4:
                    want = MEET_OVERLAP - shared
                    if want > LONG + EPS:
                        self.unmet[(a, d, b)] = 'it stands %.1f cells off to the side as well' % -shared
                        continue        # further off to the side than a room is widened: it stays a line
                    across = [(0.0, want), (want, 0.0), (want / 2, want / 2)]
                # Which way each widens to reach the other across the exit: `b` towards `a`'s middle.
                b_up = middle(two)[other] < middle(one)[other]
                done = None
                for grow_a, grow_b in along:
                    for wide_a, wide_b in across:
                        new_a, new_b = list(one), list(two)
                        new_a[high if sign > 0 else low] += sign * grow_a
                        new_b[low if sign > 0 else high] -= sign * grow_b
                        new_b[2 * other + (1 if b_up else 0)] += wide_b if b_up else -wide_b
                        new_a[2 * other + (0 if b_up else 1)] += -wide_a if b_up else wide_a
                        why = fits({a: new_a, b: new_b}) if self.across(new_a, new_b, d) else 'no stretch brings it across that side'
                        if not why:
                            done = (new_a, new_b, grow_a + grow_b, wide_a + wide_b, grow_a + wide_a, grow_b + wide_b)
                            break
                        self.unmet[(a, d, b)] = self.unmet[(a, d, b)] or why
                    if done:
                        break
                if not done:
                    continue
                for m, new, met, by, side in ((a, done[0], b, done[4], d), (b, done[1], a, done[5], BACK[d])):
                    if any(abs(new[i] - boxes[m][i]) > EPS for i in range(4)):
                        self.stretched.setdefault(m, []).append({'by': by, 'side': side, 'to': met})
                    boxes[m] = new
                    middles[m] = middle(new) + (self.point[m][2],)
                self.unmet.pop((a, d, b), None)
                rows.append({'from': a, 'exit': d, 'to': b, 'along': done[2], 'across': done[3]})
                changed = True
            if not changed:
                break
        # A stair to the next storey that Pandora draws more than a cell aside: the room it leads to, or the one it
        # leaves, or each half, is stretched towards the other until their middles' cells are a cell apart, and the
        # stair is then one that leans (shown()). Along one axis only: a stair has no side on the diagonal.
        for a, d, b in sorted(way for way in self.ways if way[1] in RISE):
            if self.point[b][2] - self.point[a][2] != RISE[d] or self.shown(a, d, b, middles):
                continue
            (ax, ay), (bx, by) = centre_cell(*middles[a][:2]), centre_cell(*middles[b][:2])
            east, north = bx - ax, by - ay
            if (east != 0 and north != 0) or max(abs(east), abs(north)) > STEP_REACH + 1:
                continue
            axis, sign, far = (0, 1 if east > 0 else -1, abs(east)) if east else (1, 1 if north > 0 else -1, abs(north))
            done = None
            for grow_a, grow_b in ((far - 1.0, far - 1.0), (0.0, 2.0 * (far - 1)), (2.0 * (far - 1), 0.0)):
                new_a, new_b = list(boxes[a]), list(boxes[b])
                new_a[2 * axis + (1 if sign > 0 else 0)] += sign * grow_a
                new_b[2 * axis + (0 if sign > 0 else 1)] -= sign * grow_b
                new = {a: new_a, b: new_b}
                now = Moved(middles, {m: middle(box) + (self.point[m][2],) for m, box in new.items()})
                if self.shown(a, d, b, now) and not fits(new):
                    done = (new_a, new_b, grow_a + grow_b, grow_a, grow_b)
                    break
            if not done:
                continue
            toward = ('e' if sign > 0 else 'w') if axis == 0 else ('n' if sign > 0 else 's')
            for m, new, met, by, side in ((a, done[0], b, done[3], toward), (b, done[1], a, done[4], BACK[toward])):
                if any(abs(new[i] - boxes[m][i]) > EPS for i in range(4)):
                    self.stretched.setdefault(m, []).append({'by': by, 'side': side, 'to': met})
                boxes[m] = new
                middles[m] = middle(new) + (self.point[m][2],)
            rows.append({'from': a, 'exit': d, 'to': b, 'along': done[2], 'across': 0.0})
        for m, (west, east, south, north) in boxes.items():
            self.rect[m] = ((west + east) / 2, (south + north) / 2, east - west, north - south)
        return rows

    # --- Bending: what a stretch along the exit does not close ----------------------------------------------

    def bend_exits(self):
        """Step 10's last part (`place.stretch: "any"`): for every level exit that is still a line, the first of
        these that closes it, opens no exit that was a step, takes no stair from over its foot and stands in no room:

          tuck     the room stands on another side than the exit names: it is cut to the half of its cell on the
                   side the exit names, and the room it is entered from runs on under (beside) it.
          pass     a room stands in the way: the room stretched is a strip along the edge of the cells between, and
                   each room in the way is cut by the strip's width.
          an L     the room stands far off to the side: one room is stretched along the exit and the other across
                   it until they share the side, however far.
          move     the few rooms behind the exit (PART_MAX at most), in Pandora's shape, are moved as a whole to
                   stand across the side the exit names.

        The rows of what was done; what could not be says so in `unmet`."""
        touching = collections.defaultdict(list)
        for way in self.ways:
            touching[way[0]].append(way)
            touching[way[2]].append(way)
        by_storey = collections.defaultdict(list)
        for m in sorted(self.point):
            by_storey[self.point[m][2]].append(m)
        ways_set = set(self.ways)
        pinned = {m for chain in self.columns for m in chain} | self.fixed | ({self.entrance} if self.entrance is not None else set())
        cap = min(MAX_SIZE, self.stretch_max)

        def state(rooms):
            ways = {way for m in rooms for way in touching[m] if self.drawn(way[0], way[1])}
            jumps = {way for way in ways if self.jump(*way)}
            stacked = {way for way in ways if way[1] in RISE and self.point[way[2]][2] - self.point[way[0]][2] == RISE[way[1]]
                       and centre_cell(*self.rect[way[0]][:2]) == centre_cell(*self.rect[way[2]][:2])}
            return jumps, stacked

        def attempt(way, plan, text):
            """Makes the rooms of `plan` {room: box} what it says where that closes `way` and harms nothing."""
            changed = {m: box for m, box in plan.items() if any(abs(box[i] - self.box(m)[i]) > EPS for i in range(4))}
            say = (lambda *words: print('   bend', self.mm[way[0]]['name'], way[1], '|', text[:12], '|', *words)) if DEBUG else (lambda *words: None)
            if not changed or any(m in pinned for m in changed):
                say('pinned', [self.mm[m]['name'] for m in changed if m in pinned])
                return False
            for m, box in changed.items():
                w, h = box[1] - box[0], box[3] - box[2]
                if min(w, h) < MIN_SIZE - EPS or max(w, h) > cap + EPS:
                    say('size', self.mm[m]['name'], w, h)
                    return False
                for other in by_storey[self.point[m][2]]:
                    against = changed.get(other) or self.box(other)
                    if other != m and min(box[1], against[1]) - max(box[0], against[0]) > EPS and min(box[3], against[3]) - max(box[2], against[2]) > EPS:
                        say('in the way', self.mm[m]['name'], 'x', self.mm[other]['name'])
                        return False
            before, stacked = state(changed)
            old = {m: (self.rect[m], self.point[m]) for m in changed}
            for m, (west, east, south, north) in changed.items():
                moved = abs((east - west) - self.rect[m][2]) < EPS and abs((north - south) - self.rect[m][3]) < EPS
                self.rect[m] = ((west + east) / 2, (south + north) / 2, east - west, north - south)
                if moved:
                    self.point[m] = (self.rect[m][0], self.rect[m][1], self.point[m][2])
            after, still = state(changed)
            if way in after or not after < before or not stacked <= still:
                say('still' if way in after else 'opens %s' % [(self.mm[w[0]]['name'], w[1], self.mm[w[2]]['name']) for w in after - before] if after - before else 'a stair leaves its foot')
                for m, (rect, point) in old.items():
                    self.rect[m], self.point[m] = rect, point
                return False
            a, d, b = way
            for m in sorted(changed):
                self.stretched.setdefault(m, []).append({'by': max(self.rect[m][2] - old[m][0][2], self.rect[m][3] - old[m][0][3], 0.0),
                                                         'side': d if m == a else BACK[d], 'to': b if m == a else a, 'how': text})
            return True

        def tuck(a, d, b):
            axis = 0 if d in 'ew' else 1
            other = 1 - axis
            for x, y, side in ((a, b, d), (b, a, BACK[d])):        # y is cut to the half its side names; x runs on beside it
                bx, by_ = self.box(x), self.box(y)
                low, high = max(bx[2 * axis], by_[2 * axis]), min(bx[2 * axis + 1], by_[2 * axis + 1])
                if high - low < 2 * MIN_SIZE - EPS:
                    continue
                line = (low + high) / 2
                nx, ny = list(bx), list(by_)
                if side in 'en':                                   # y stands on the far side of the line, x on the near
                    nx[2 * axis + 1], ny[2 * axis] = line, line
                else:
                    nx[2 * axis], ny[2 * axis + 1] = line, line
                nx[2 * other], nx[2 * other + 1] = min(bx[2 * other], by_[2 * other]), max(bx[2 * other + 1], by_[2 * other + 1])
                yield {x: nx, y: ny}, 'tucked: %s is cut to the %s half of its cell and %s runs on beside it, so that the exit %s is a step' % (
                    self.mm[y]['name'], SIDE[side], self.mm[x]['name'], SIDE[d])

        def squeeze(a, d, b):
            axis = 0 if d in 'ew' else 1
            other, sign = 1 - axis, 1 if d in 'en' else -1
            one, two = self.box(a), self.box(b)
            gap = (two[2 * axis] - one[2 * axis + 1]) if sign > 0 else (one[2 * axis] - two[2 * axis + 1])
            low, high = max(one[2 * other], two[2 * other]), min(one[2 * other + 1], two[2 * other + 1])
            if gap <= EPS:
                return
            # Where the strip may run: inside both rooms' breadth where they share any, else along either room's.
            spans = [(low, high)] if high - low > MIN_SIZE - EPS else [(one[2 * other], one[2 * other + 1]), (two[2 * other], two[2 * other + 1])]
            for span_low, span_high in spans:
                for width in (0.5, MIN_SIZE):
                    if span_high - span_low < width - EPS:
                        continue
                    for at in (span_low, span_high - width):
                        for grower, towards, reach in ((a, sign, gap), (b, -sign, gap)):
                            box = list(self.box(grower))
                            box[2 * axis + (1 if towards > 0 else 0)] += towards * reach
                            box[2 * other], box[2 * other + 1] = at, at + width
                            plan = {grower: box}
                            # The other room is widened to the strip where the two share none of the side.
                            mate = b if grower == a else a
                            mbox = list(self.box(mate))
                            if min(mbox[2 * other + 1], at + width) - max(mbox[2 * other], at) < min(BESIDE_OVERLAP, width * 0.5) - 1e-4:
                                mbox[2 * other], mbox[2 * other + 1] = min(mbox[2 * other], at), max(mbox[2 * other + 1], at + width)
                                plan[mate] = mbox
                            ok = True
                            for m in by_storey[self.point[a][2]]:
                                if m in (a, b):
                                    continue
                                room = self.box(m)
                                if min(box[1], room[1]) - max(box[0], room[0]) <= EPS or min(box[3], room[3]) - max(box[2], room[2]) <= EPS:
                                    continue
                                cut = list(room)             # the room in the way keeps the larger part beside the strip
                                below, above = at - room[2 * other], room[2 * other + 1] - (at + width)
                                if below > EPS and above > EPS:
                                    ok = False
                                    break
                                if above >= below:
                                    cut[2 * other] = at + width
                                else:
                                    cut[2 * other + 1] = at
                                plan[m] = cut
                            if ok:
                                yield plan, 'passed: %s is a strip %g wide along the edge of the cells between, and the rooms in its way are cut by as much, so that the exit %s from %s is a step' % (
                                    self.mm[grower]['name'], width, SIDE[d], self.mm[a]['name'])

        def ell(a, d, b):
            axis = 0 if d in 'ew' else 1
            other, sign = 1 - axis, 1 if d in 'en' else -1
            one, two = self.box(a), self.box(b)
            gap = (two[2 * axis] - one[2 * axis + 1]) if sign > 0 else (one[2 * axis] - two[2 * axis + 1])
            if gap < -EPS:
                return
            gap = max(gap, 0.0)
            shared = min(one[2 * other + 1], two[2 * other + 1]) - max(one[2 * other], two[2 * other])
            if shared >= BESIDE_OVERLAP - 1e-4:
                return
            want = MEET_OVERLAP - shared
            b_up = (two[2 * other] + two[2 * other + 1]) < (one[2 * other] + one[2 * other + 1])
            for grow_a, grow_b in ((gap, 0.0), (0.0, gap), (gap / 2, gap / 2)):
                for wide_a, wide_b in ((0.0, want), (want, 0.0)):
                    new_a, new_b = list(one), list(two)
                    new_a[2 * axis + (1 if sign > 0 else 0)] += sign * grow_a
                    new_b[2 * axis + (0 if sign > 0 else 1)] -= sign * grow_b
                    new_b[2 * other + (1 if b_up else 0)] += wide_b if b_up else -wide_b
                    new_a[2 * other + (0 if b_up else 1)] += -wide_a if b_up else wide_a
                    yield {a: new_a, b: new_b}, 'an L: stretched %g cells along the exit and %g across it to share the side, so that the exit %s from %s is a step' % (
                        gap, want, SIDE[d], self.mm[a]['name'])

        def move(a, d, b):
            axis = 0 if d in 'ew' else 1
            other = 1 - axis
            for stay, go, side in ((a, b, d), (b, a, BACK[d])):
                # The rooms that go with it: those it is joined to by a step (a way already a jump, a stair to a far
                # floor among them, holds nothing in place).
                part, stack = {go}, [go]
                while stack and len(part) <= PART_MAX:
                    m = stack.pop()
                    for n, way in self.links[m]:
                        if n in part or (m == go and n == stay):
                            continue
                        if all(self.jump(*link) for link in ((m, way, n), (n, BACK[way], m)) if link in ways_set):
                            continue
                        part.add(n)
                        stack.append(n)
                if len(part) > PART_MAX or stay in part or part & pinned:
                    if DEBUG:
                        print('   bend', self.mm[a]['name'], d, '| move | the part behind %s: %d rooms%s' % (self.mm[go]['name'], len(part), ', pinned' if part & pinned else ''))
                    continue
                sbox, gbox = self.box(stay), self.box(go)
                sign = 1 if side in 'en' else -1
                along = (sbox[2 * axis + 1] - gbox[2 * axis]) if sign > 0 else (sbox[2 * axis] - gbox[2 * axis + 1])
                breadth = gbox[2 * other + 1] - gbox[2 * other]
                for across in ((sbox[2 * other] + sbox[2 * other + 1]) / 2 - breadth / 2 - gbox[2 * other], 0.0,
                               sbox[2 * other] - gbox[2 * other], sbox[2 * other + 1] - gbox[2 * other + 1]):
                    shift = [0.0, 0.0]
                    shift[axis], shift[other] = along, across
                    plan = {}
                    for m in part:
                        box = self.box(m)
                        plan[m] = [box[0] + shift[0], box[1] + shift[0], box[2] + shift[1], box[3] + shift[1]]
                    yield plan, 'moved (%+g, %+g) cells%s to stand across the %s side of %s, where its exit leads' % (
                        shift[0], shift[1], ' with the %d rooms behind it' % (len(part) - 1) if len(part) > 1 else '', SIDE[side], self.mm[stay]['name'])

        rows = []
        for _ in range(3):
            changed = False
            for way in sorted(self.lines()):
                a, d, b = way
                if d not in STEP or not self.line(a, d, b):
                    continue
                done = None
                # With `place.cells: "whole"` no room is cut: the two bends that cut one (tuck, pass) are not tried.
                for name, plans in ((('an L', ell), ('move', move)) if self.whole else (('tuck', tuck), ('pass', squeeze), ('an L', ell), ('move', move))):
                    for plan, text in plans(a, d, b):
                        if attempt(way, plan, text):
                            done = (name, text, sorted(plan))
                            break
                    if done:
                        break
                if done:
                    rows.append({'from': a, 'exit': d, 'to': b, 'by': done[0], 'how': done[1], 'rooms': done[2]})
                    self.unmet.pop(way, None)
                    changed = True
            if not changed:
                break
        return rows

    def why(self, a, d, b):
        """Why an exit is a jump, in words, for the layer's `lines` and `stubs` and the report: what Pandora draws."""
        at = {a: self.place(a), b: self.place(b)}
        storeys = at[b][2] - at[a][2]
        cells = max(abs(at[a][0] - at[b][0]), abs(at[a][1] - at[b][1]))
        if d in STEP:
            if storeys:
                rise = (self.height(b) - self.height(a)) / self.storey_height()
                return 'Pandora draws the passage %s %.1f storeys in %s' % ('up' if rise > 0 else 'down', abs(rise), 'one step' if cells <= LONG + EPS else '%.1f cells' % cells)
            one, two = self.box(a), self.box(b)
            axis = 0 if d in 'ew' else 1
            gap = (two[2 * axis] - one[2 * axis + 1]) if d in 'en' else (one[2 * axis] - two[2 * axis + 1])
            if gap < -EPS:
                return 'it stands %s, not %s: Pandora draws the room on another side than the exit names' % (self.bearing(at[a], at[b]), SIDE[d])
            return '%.1f cells off and not stretched to meet: %s' % (cells, self.unmet.get((a, d, b)) or self.unmet.get((b, BACK[d], a)) or 'no room in line to stretch')
        if storeys * RISE[d] <= 0:
            return 'the way %s leads to a room Pandora draws %s' % (SIDE[d], 'on its own storey, %.1f cells off' % cells if storeys == 0 else 'the other way, %d storeys' % abs(storeys))
        if cells < 1 - EPS:
            return 'a stair of %d storeys in its own column: Pandora draws no room between' % abs(storeys)
        return 'a stair of %d %s and %.1f cells aside' % (abs(storeys), 'storey' if abs(storeys) == 1 else 'storeys', cells)

    @staticmethod
    def bearing(a, b):
        east, north = b[0] - a[0], b[1] - a[1]
        if abs(east) > abs(north):
            return 'east' if east > 0 else 'west'
        return 'north' if north > 0 else 'south'

    # --- Sizes ------------------------------------------------------------------------------------------------

    def tile(self):
        """Step 5 of the head: each room its cell, cut half way to every room nearer than a cell."""
        bounds = {m: [x - 0.5, x + 0.5, y - 0.5, y + 0.5] for m, (x, y, _) in self.point.items()}
        by_storey = collections.defaultdict(list)
        for m, at in self.point.items():
            by_storey[at[2]].append(m)

        def cut(a, b, axis):
            pa, pb = self.point[a][axis], self.point[b][axis]
            low, high = (a, b) if pa < pb else (b, a)
            middle = (pa + pb) / 2
            bounds[low][2 * axis + 1] = min(bounds[low][2 * axis + 1], middle)
            bounds[high][2 * axis] = max(bounds[high][2 * axis], middle)

        def shared(a, b, axis):
            return min(bounds[a][2 * axis + 1], bounds[b][2 * axis + 1]) - max(bounds[a][2 * axis], bounds[b][2 * axis])

        alike = []
        for ids in by_storey.values():
            ids.sort()
            for index, a in enumerate(ids):
                for b in ids[index + 1:]:
                    dx, dy = abs(self.point[a][0] - self.point[b][0]), abs(self.point[a][1] - self.point[b][1])
                    if dx >= 1 - EPS or dy >= 1 - EPS or (dx < EPS and dy < EPS):
                        continue
                    if abs(dx - dy) > EPS:
                        cut(a, b, 0 if dx > dy else 1)
                        continue
                    joined = [d for other, d in self.links[a] if other == b and d in STEP]
                    if joined:
                        cut(a, b, 0 if joined[0] in 'ew' else 1)
                    else:
                        alike.append((a, b))
        for a, b in alike:
            # As far apart east as north, and no exit between them: cut only where the other lines left them
            # overlapping, across the axis they overlap less on (north where alike).
            over_x, over_y = shared(a, b, 0), shared(a, b, 1)
            if over_x > EPS and over_y > EPS:
                cut(a, b, 0 if over_x < over_y - EPS else 1)
        for m, (west, east, south, north) in bounds.items():
            self.rect[m] = ((west + east) / 2, (south + north) / 2, east - west, north - south)

    # --- What came out ---------------------------------------------------------------------------------------

    def overlap(self, a, b):
        if self.point[a][2] != self.point[b][2] or self.frame.get(a) != self.frame.get(b):
            return False
        (ax, ay, aw, ah), (bx, by, bw, bh) = self.rect[a], self.rect[b]
        return (min(ax + aw / 2, bx + bw / 2) - max(ax - aw / 2, bx - bw / 2) > EPS
                and min(ay + ah / 2, by + bh / 2) - max(ay - ah / 2, by - bh / 2) > EPS)

    def clashes(self):
        """The pairs of rooms that share a place: rectangles overlapping on one storey, or a room cut under the
        smallest a room may be."""
        ids = sorted(self.rect)
        found = [(a, b) for index, a in enumerate(ids) for b in ids[index + 1:] if self.overlap(a, b)]
        return found + [(m, m) for m in ids if min(self.rect[m][2], self.rect[m][3]) < MIN_SIZE - EPS]

    def place(self, m):
        """Where a room stands as it is written: the centre of its rectangle and its storey."""
        return (self.rect[m][0], self.rect[m][1], self.point[m][2])

    def exits(self):
        """Every exit between two rooms of the area, judged by the rectangles' centres (kind())."""
        at = {m: self.place(m) for m in self.members}
        rows = []
        for a, d, b in self.ways:
            line = self.drawn(a, d) and self.line(a, d, b)
            kind = self.kind(a, d, b, at)
            if self.frame.get(a) != self.frame.get(b):
                kind = 'crossing'       # into or out of the space inside (nest())
            elif kind == 'long' and d in STEP and not self.jump(a, d, b):
                kind = 'beside'         # two rooms stretched to meet: their centres are apart, their sides are not
            rows.append({'from': a, 'exit': d, 'to': b, 'kind': kind, 'line': line, 'stub': self.drawn(a, d) and self.stub(a, d, b),
                         'cells': round(math.hypot(at[b][0] - at[a][0], at[b][1] - at[a][1]), 2), 'storeys': at[b][2] - at[a][2]})
        return rows

    def storeys(self):
        count = collections.Counter(at[2] for at in self.point.values())
        return dict(sorted(count.items()))


# --- An area of the real maps -------------------------------------------------------------------------------

def load(args):
    from bake.inputs.pandora_match import load_mmapper, overlay_keys
    from bake.shared import keys as room_keys
    with open(args.match, encoding='utf-8') as handle:
        match = json.load(handle)
    with open(args.areas, encoding='utf-8') as handle:
        configs = {cfg['name']: cfg for cfg in json.load(handle)['areas']}
    mm = load_mmapper(args.map)
    verdict, why = room_keys.lineage(mm, room_keys.read_lineage())
    if verdict == 'other':
        raise SystemExit('%s is of another lineage: %s' % (args.map, why))
    return match, configs, mm, overlay_keys(mm)


def match_problem(name, area, by_key):
    missing = sorted({k for k in area.get('mask', ()) if k not in by_key}
                     | {row[end] for kind in ('anchors', 'checks') for row in area.get(kind, ())
                        for end in ('room', 'from') if row.get(end) and row[end] not in by_key})
    if not missing:
        return None
    more = ' (+%d more)' % (len(missing) - 6) if len(missing) > 6 else ''
    return '%s: match names rooms missing from the map (%s%s): run tools/pandora_match.py again' % (name, ', '.join(missing[:6]), more)


def refusal(name, cfg, area, draft=False):
    if cfg is None or area is None:
        return 'no area %r in the areas or in the match' % name
    if not area.get('ok'):
        return 'the matcher refused %s: %s' % (name, area.get('message', ''))
    if area.get('draft') and not draft:
        return '%s is a draft: not to be built on (--draft with an --out of its own, or --dry, places it as a dry run)' % name
    if area.get('kind') != 'local_space':
        return '%s is of kind %s: only a local space is placed (the surface placers that held the land to Pandora were deleted 2026-11-02)' % (name, area.get('kind'))
    if cfg.get('place', {}).get('pieces', 'beside') not in PIECES:
        return '%s: place.pieces is one of %s' % (name, ', '.join(PIECES))
    if cfg.get('place', {}).get('floor', FLOORS[0]) not in FLOORS:
        return '%s: place.floor is one of %s' % (name, ', '.join(FLOORS))
    table = cfg.get('place', {}).get('storeys', {})
    if not isinstance(table, dict) or any(not isinstance(storey, int) for storey in table.values()):
        return '%s: place.storeys is a table {Pandora z: storey}' % name
    if sorted(table.values()) != [table[z] for z in sorted(table, key=int)]:
        return '%s: place.storeys gives a higher z a lower storey' % name
    said = cfg.get('place', {})
    if said.get('heights') not in (None,) + HEIGHTS:
        return '%s: place.heights is %s, or left out' % (name, ', '.join(HEIGHTS))
    runs = said.get('runs', [])
    if not isinstance(runs, list) or any(not isinstance(row, dict) or not all(isinstance(row.get(end), str) and row[end] for end in ('from', 'to'))
                                         or row.get('exit') not in RISE or row.get('bearing', 'n') not in STEP
                                         or not isinstance(row.get('rise', 1.0), (int, float)) or isinstance(row.get('rise'), bool) or row.get('rise', 1.0) <= 0
                                         or not isinstance(row.get('rooms', []), list) for row in runs):
        return ('%s: place.runs is a list of {"from": room, "exit": "u" | "d", "to": room, "bearing": "n" | "e" | "s" | "w" (or unsaid), '
                '"rise": units over 0 (or unsaid), "rooms": [rooms] (or unsaid), "why"}' % name)
    if runs and said.get('heights'):
        return ("%s: place.runs goes without place.heights: the client draws the ledge of a way along the ground only for a pair its own "
                "rule finds, and it finds none in a space of stated heights" % name)
    if runs and table:
        return '%s: place.runs goes with the rule, not with a table of storeys' % name
    if said.get('slopes') and said.get('heights') != 'stated' and not runs:
        return ('%s: place.slopes needs place.heights "stated": a room written on its neighbours\' storey stands beside the room a way '
                'up or down joins it to, and the client\'s own rule would raise one of the two again' % name)
    if said.get('slopes') and table:
        return '%s: place.slopes goes with the rule, not with a table of storeys' % name
    if cfg.get('place', {}).get('lines', LINES[0]) not in LINES:
        return '%s: place.lines is %s, or unsaid' % (name, ', '.join(LINES))
    if cfg.get('place', {}).get('stretch', STRETCH[0]) not in STRETCH:
        return '%s: place.stretch is one of %s' % (name, ', '.join(STRETCH))
    if said.get('cells') not in (None,) + CELLS:
        return '%s: place.cells is %s, or unsaid' % (name, ', '.join(CELLS))
    if said.get('inside') not in (None,) + INSIDE:
        return '%s: place.inside is %s, or unsaid' % (name, ', '.join(INSIDE))
    release = said.get('release', [])
    if not isinstance(release, list) or any(not isinstance(row, dict) or not isinstance(row.get('room'), str) or not row.get('why') for row in release):
        return '%s: place.release is a list of {"room", "why"}: rooms of the area that stand in the world, not in its space' % name
    held = said.get('held', [])
    if not isinstance(held, list) or any(not isinstance(key, str) or not key for key in held) or (held and 'space' not in said):
        return ("%s: place.held is a list of rooms the area's space names and a smaller space inside it holds, "
                "and goes with place.space" % name)
    keeps = said.get('keeps', [])
    if not isinstance(keeps, list) or any(not isinstance(row, dict) or not isinstance(row.get('space'), str) or not row['space']
                                           or not isinstance(row.get('scale'), (int, float)) or not 0 < row['scale'] <= 1
                                           or not str(row.get('why', '')).strip() or row['space'] == said.get('space') for row in keeps):
        return ("%s: place.keeps is a list of {\"space\": another space's id, \"scale\": the scale it has today, over 0 and at most 1, "
                "\"why\"}" % name)
    said_leaves = cfg.get('place', {}).get('leaves', [])
    if not isinstance(said_leaves, list) or any(not isinstance(row, str) and not (isinstance(row, dict) and set(row) <= {'space', 'inside', 'why'}
                                                                                  and isinstance(row.get('inside', False), bool))
                                                for row in said_leaves):
        return ("%s: place.leaves is a list of the ids of other spaces, the ones the area's rooms leave, or of {\"space\", \"inside\": true, "
                "\"why\"} for one the area's space stands inside" % name)
    leaves = left_ids(said_leaves)
    if any(not isinstance(space, str) or not space for space in leaves) \
            or cfg.get('place', {}).get('space') in leaves or any(space.startswith('pandora:%s' % name) for space in leaves):
        return "%s: place.leaves is a list of the ids of other spaces, the ones the area's rooms leave" % name
    rejects = said.get('rejects', [])
    others = set(leaves) | {row['space'] for row in keeps}
    if not isinstance(rejects, list) or any(not isinstance(row, dict) or not isinstance(row.get('space'), str) or not row['space']
                                             or not str(row.get('why', '')).strip() or row['space'] == said.get('space')
                                             or row['space'].startswith('pandora:%s' % name) or row['space'] in others for row in rejects) \
            or len({row['space'] for row in rejects}) != len(rejects):
        return ("%s: place.rejects is a list of {\"space\": another space's id, \"why\"}, each once, none the area's own space "
                "nor one it leaves or keeps" % name)
    return ''


def left_ids(leaves):
    """The ids of the spaces an area's rooms leave (`place.leaves`: ids, or {"space", "inside", "why"})."""
    return [row if isinstance(row, str) else row.get('space') for row in leaves]


def anchor_of(cfg, area):
    """The way in the space is entered by as the layout sees it: the area's `place.anchor` (the id of an anchor
    or a check, or the way said outright: {"room", "exit", "to"}), else the first way in across a side, a door
    one walks through and a model seen from outside, else the first way down or up."""
    ways = area.get('anchors', []) + area.get('checks', [])
    said = cfg.get('place', {}).get('anchor')
    if isinstance(said, dict):
        return {'from': said['room'], 'exit': said['exit'], 'room': said['to']}
    if said:
        for row in ways:
            if row['id'] == said:
                return row
        raise SystemExit('place.anchor %r is no anchor or check of %s' % (said, cfg['name']))
    for row in ways:
        if row['exit'] in STEP:
            return row
    return ways[0] if ways else None


def stated_look(said, members, mm, keys):
    """What the area's `place` says of the place as a whole, beyond where its rooms stand: (the space's fields,
    {room key: the room's fields}, the numbers). `floor` is the space's (its dry rooms under rock laid with the
    cave's rock). `region` goes to the rooms MMapper files under no area, which the client gives no region: the
    others keep the region of their area."""
    space, rooms, numbers = {}, {}, {}
    if said.get('floor'):
        space['floor'] = said['floor']
        numbers['floor'] = said['floor']
    if said.get('region'):
        named = sorted(keys[m] for m in members if not mm[m].get('area'))
        rooms = {key: {'region': said['region']} for key in named}
        numbers['region'] = {'name': said['region'], 'rooms': len(named)}
    return space, rooms, numbers


def evidence_of(placement, keys, m):
    """A line's evidence: "pandora:mume2015:<pd id>" for a room Pandora places (and how its piece was moved);
    "pandora:mume2015:~<the neighbour's pd id>:<side>" for a room derived from a neighbour, then why and how."""
    how = placement.how[m]
    sloped = placement.sloped.get(m)
    tail = '' if sloped is None else "; written on storey %+d, not %+d, with the rooms it is joined to along the ground, its floor %+.1f off that storey's" % (
        sloped['to'] + placement.ground, sloped['from'] + placement.ground, sloped['elevation'])
    moved = ''.join('; ' + row['how'] for row in placement.stretched.get(m, []) if row.get('how', '').startswith('moved'))
    by = placement.snap_by.get(m)
    snapped = '' if by is None else ('; stood (%+g, %+g) cells from where Pandora draws it, over the foot of its stair: Pandora draws a room '
                                     'under a cell aside from the room over or under it so that both show' % by)
    by = placement.spread_by.get(m)
    spread = '' if by is None else ('; stood (%+g, %+g) cells from where Pandora draws it against the room the space is entered by, '
                                    'with every room on its side of a room Pandora draws nearer than a cell, so that none is cut' % by)
    ran = ''.join('; moved (%+g, %+g) cells and %+d storeys, its height kept, with the %d rooms %s the way %s of %s, which runs along the ground (place.runs)' % (
        row['by'][0] + 0.0, row['by'][1] + 0.0, row['by'][2], len(row['rooms']), 'behind' if row['behind'] else 'before', SIDE[row['exit']], keys[row['from']])
                  for row in placement.run_by.get(m, []))
    return evidence_before_slopes(placement, keys, m, how) + ran + snapped + spread + tail + moved


def evidence_before_slopes(placement, keys, m, how):
    if m in placement.pulled:
        row = placement.pulled[m]
        base = dict(placement.pulled)
        placement.pulled = {}
        text = evidence_before_slopes(placement, keys, m, how)
        placement.pulled = base
        return '%s; moved %g cells %s along its passage, which is as much longer, to stand at the way to %s' % (
            text, row['by'], SIDE[row['side']], keys[row['to']])
    if how['by'] == 'pandora':
        for piece in placement.pieces:
            if piece['moved'] and m in piece['rooms']:
                a, d, b = piece['door']
                return '%s; moved (%+g, %+g) cells and %+d storeys with its piece of %d rooms, %s: %s of %s' % (
                    how['evidence'], piece['shift'][0], piece['shift'][1], piece['shift'][2], len(piece['rooms']),
                    'as the area says, behind its door' if piece.get('said') else 'to stand at its door', SIDE[d], keys[a])
        return how['evidence']
    if how['near'] is None:
        return 'pandora:%s:~none; %s; %s' % (SOURCE, how['why'], how['text'])
    near = placement.how[how['near']]
    return 'pandora:%s:~%s:%s; %s; %s' % (SOURCE, near['pd'] if near.get('pd') is not None else 'none', SIDE.get(how['code'], how['code']),
                                        how['why'], how['text'] % keys[how['near']])


def build(name, cfg, area, match, mm, keys, pieces=None, storeys=None):
    """The area's section of the layer: (spaces, rooms, numbers, placement). `pieces` and `storeys` are the command
    line's, over the area's own: `storeys` "even" leaves the area's table out."""
    by_key = {k: i for i, k in keys.items()}
    problem = match_problem(name, area, by_key)
    if problem:
        raise SystemExit(problem)
    said = cfg.get('place', {})
    # `place.release`: rooms of the area that are NOT of its space: they stand in the world, by a hand's position in a
    # layer over this one (Moria: Durin's Tower and the peak of Zirakzigil). Left out of the mask before anything is placed.
    released = [row['room'] for row in said.get('release', [])]
    if any(key not in area['mask'] for key in released):
        raise SystemExit("%s: place.release names a room that is not the area's" % name)
    if released:
        area = dict(area, mask=type(area['mask'])(k for k in area['mask'] if k not in released))
    members = [by_key[k] for k in area['mask']]
    pairs = {by_key[k]: match['rooms'][k] for k in area['mask'] if k in match['rooms']}
    also = [by_key[k] for k in said.get('also', []) if k in by_key and k not in area['mask']]
    if len(also) != len(said.get('also', [])):
        raise SystemExit("%s: place.also names a room the map lacks, or one of the area's own" % name)
    anchor = anchor_of(cfg, area)
    table = said.get('storeys') if storeys != 'even' else None
    ends = lambda row: dict(row, **{end: by_key[row[end]] for end in ('from', 'to') if end in row})
    moves = [(by_key[row['from']], row['exit'], by_key[row['to']], tuple(row['by']), row.get('why', ''),
              [by_key[k] for k in row['rooms']] if 'rooms' in row else None, row.get('height')) for row in said.get('moves', [])]
    lost = sorted({row[end] for row in said.get('runs', []) for end in ('from', 'to') if row[end] not in by_key}
                  | {k for row in said.get('runs', []) for k in row.get('rooms', []) if k not in by_key})
    if lost:
        raise SystemExit('%s: place.runs names a room the map lacks: %s' % (name, ', '.join(lost)))
    runs = [(by_key[row['from']], row['exit'], by_key[row['to']], row.get('bearing'), row.get('rise'),
             [by_key[k] for k in row['rooms']] if 'rooms' in row else None, row.get('why', '')) for row in said.get('runs', [])]
    placement = Placement(mm, members, pairs, area.get('step', 2.3), said.get('o'), said.get('z_ref'),
                          by_key.get(anchor['room']) if anchor else None, pieces or said.get('pieces', 'beside'), also, moves,
                          said.get('lines'), said.get('stretch_max', 3), table=table, columns=[ends(row) for row in said.get('columns', [])],
                          slopes=bool(said.get('slopes')), pieces_max=said.get('pieces_max'), stretch=said.get('stretch', STRETCH[0]),
                          fixed=[by_key[row['room']] for kind in ('anchors', 'checks') for row in area.get(kind, [])
                                 if row['room'] in area['mask'] and row['from'] not in area['mask']],
                          cells=said.get('cells'), inside=said.get('inside'), runs=runs)
    # `place.held`: the rooms the space names that a smaller space inside it holds. Named in the space's `rooms`, so
    # that the space still claims them and the space inside stays nested in it; never placed: they stand in their
    # own space's frame.
    held = sorted(said.get('held', []))
    if any(key not in by_key or key in area['mask'] or key in said.get('also', []) for key in held):
        raise SystemExit("%s: place.held names a room the map lacks, or one the area places" % name)
    stated = said.get('heights') == 'stated'
    own = 'space' not in said
    outer = said.get('space', 'pandora:%s' % name)
    # The space inside the area's (Placement.nest()): its rooms' lines are in its own frame.
    inner = 'pandora:%s:inside' % name
    rooms = {}
    for m in placement.members:
        x, y, w, h = placement.rect[m]
        evidence = evidence_of(placement, keys, m)
        space = inner if m in placement.frame else outer
        entry = {'position': {'at': [number(x), number(y), placement.point[m][2] + placement.ground], 'frame': space,
                              'origin': ORIGIN, 'evidence': evidence}}
        shaped = [row for row in placement.stretched.get(m, []) if not row.get('how', '').startswith('moved')]
        if shaped:
            entry['size'] = {'cells': [number(w), number(h)], 'frame': space, 'origin': ORIGIN,
                             'evidence': 'pandora:%s: %s' % (SOURCE, '; '.join(
                                 row['how'] if 'how' in row else
                                 'made %g cells longer %s to meet %s, so that the exit is a step and no line' % (row['by'], SIDE[row['side']], keys[row['to']])
                                 for row in shaped))}
        elif w < 1 - EPS or h < 1 - EPS:
            entry['size'] = {'cells': [number(w), number(h)], 'frame': space, 'origin': ORIGIN,
                             'evidence': 'pandora:%s: rooms nearer than a cell here, each cut half way to the next' % SOURCE}
        if abs(placement.elevation[m]) > EPS or runs:
            # With `place.runs` every room says its elevation, 0.0 on its floor: the space says no `heights`, and a
            # hand's elevation on every room is what keeps the client's own rule from raising one (14).
            entry['elevation'] = number(placement.elevation[m])
        rooms[keys[m]] = entry
    ledges = {}
    for row in placement.ran:
        found = placement.ledge(row['from'], row['exit'], row['to'])
        if found is not None:
            lower, upper, rise = found
            ledges[(row['from'], row['exit'])] = number(rise)
            rooms[keys[lower]]['climb'] = {'rise': number(rise), 'origin': ORIGIN,
                                           'evidence': 'pandora:%s: place.runs: the way up to %s runs along the ground%s' % (
                                               SOURCE, keys[upper], ' (%s)' % row['why'] if row['why'] else '')}
    space = outer
    names = collections.Counter(mm[m]['area'] for m in members if mm[m]['area'])
    title = said.get('name') or (min(names, key=lambda n: (-names[n], n)) if names else name)
    tally = collections.Counter(placement.how[m]['by'] for m in members)
    words = ("pandora:%s: the %d rooms of the area %s, %d placed by Pandora's coordinates and %d from their neighbours "
             "(tools/pandora_place.py); storeys from Pandora's z%s, the main floor (z %d) the ground storey"
             % (SOURCE, len(members), name, tally['pandora'], len(members) - tally['pandora'],
                " by the area's table" if table else '', placement.z_ref))
    if also:
        words += "; with %d rooms of the space that are not the area's, placed from their neighbours" % len(also)
    if held:
        words += ("; and %d rooms the space names that a space inside it holds, named here so that it stays inside this one, "
                  "and not placed" % len(held))
    # `place.rooms: "found"` (the valley and its catacombs, 2026-10-02): the space is one the rules JOINED from pieces
    # (S-18), under the id the found layer gives it. An entry that lists rooms makes the space a hand's
    # (SpaceRules.apart_ids()), which S-18 never takes as a piece, and the rules then find the pieces again. So the
    # entry says placement fields only, the members are the found layer's (SpaceEntries.resolve_entry()), and the
    # area's numbers name them (`members`) for the tools and the tests.
    if said.get('rooms') not in (None, 'found'):
        raise SystemExit('%s: place.rooms is "found" or not said' % name)
    listed = sorted([keys[m] for m in placement.members] + held)
    entry = {'name': title} if said.get('rooms') == 'found' else {'name': title, 'rooms': listed}
    if own:
        entry.update({'origin': ORIGIN, 'evidence': words})
    else:
        entry['note'] = words
    # `place.entered` (an anchor's or a check's id): the way written as the space's anchor where a hand moved the main
    # entrance off the way the area is placed from (`place.anchor`), so that the rooms keep their places: the Zaugurz
    # Outpost is placed from the crack (K1) and entered by its big cave mouth east of High Ledge 8604 (K5; MAPEDIT.58
    # L17 item 13, docs/tasks/archive/height-field/entrances.md). Or the way said outright ({"room", "exit", "to"}), as
    # `place.anchor` may be: the old dwarven mine is placed from the Icy Blackness's way out west to Bottom of a
    # Waterfall 8210, a way out only, and entered down from A Small Depression 8224 (the user, 2026-10-21, MAPEDIT).
    entered = said.get('entered')
    if isinstance(entered, dict):
        anchor_written = {'from': entered['room'], 'exit': entered['exit'], 'room': entered['to']}
    elif entered:
        rows = [row for kind in ('anchors', 'checks') for row in area.get(kind, []) if row.get('id') == entered]
        if not rows:
            raise SystemExit('%s: place.entered %r is no anchor or check' % (name, entered))
        anchor_written = rows[0]
    else:
        anchor_written = anchor
    if anchor_written is not None:
        entry['anchor'] = {'room': anchor_written['from'], 'side': SIDE[anchor_written['exit']], 'to': anchor_written['room']}
    if said.get('icon'):
        entry['icon'] = said['icon']
    if stated:
        entry['heights'] = 'stated'     # OverlaySchema.HEIGHTS: the client's own elevation rule raises no room of the space
    look_space, look_rooms, look_numbers = stated_look(said, members, mm, keys)
    entry.update(look_space)
    for key, fields in look_rooms.items():
        rooms[key].update(fields)
    exits = placement.exits()
    named = lambda row: {'from': keys[row['from']], 'exit': row['exit'], 'to': keys[row['to']], 'cells': row['cells'],
                         'storeys': row['storeys'], 'names': '%s -> %s' % (mm[row['from']]['name'], mm[row['to']]['name'])}
    storeys = {s + placement.ground: n for s, n in placement.storeys().items()}
    off = lambda v: abs(v - round(v)) > EPS
    numbers = {
        'kind': area['kind'], 'space': space, 'o': list(placement.o), 'z_ref': placement.z_ref, 'step': placement.step,
        'ground_storey': placement.ground, 'rooms': len(members), 'from_pandora': tally['pandora'],
        'interpolated': tally['interpolated'], 'split': tally['split'],
        'storeys': {str(s): n for s, n in storeys.items()}, 'storey_range': [min(storeys), max(storeys)],
        'fractional': sum(1 for m in placement.members if off(placement.rect[m][0]) or off(placement.rect[m][1])),
        'sized': sum(1 for m in placement.members if placement.rect[m][2] < 1 - EPS or placement.rect[m][3] < 1 - EPS),
        'raised': sum(1 for m in placement.members if placement.elevation[m] > EPS),
        'clashes': [[keys[a], keys[b]] for a, b in placement.clashes()],
        'exits': dict(sorted(collections.Counter(row['kind'] for row in exits).items())),
        'long': [named(row) for row in exits if row['kind'] == 'long'],
        'ramps': [named(row) for row in exits if row['kind'] == 'ramp'],
        'derived': [{'room': keys[m], 'name': mm[m]['name'], 'by': placement.how[m]['by'],
                     'at': rooms[keys[m]]['position']['at'], 'evidence': rooms[keys[m]]['position']['evidence']}
                    for m in placement.members if placement.how[m]['by'] != 'pandora'],
        'pieces': [{'rooms': len(piece['rooms']), 'moved': piece['moved'], 'shift': [number(v) for v in piece['shift']],
                    'door': {'from': keys[piece['door'][0]], 'exit': piece['door'][1], 'to': keys[piece['door'][2]],
                             'names': '%s -> %s' % (mm[piece['door'][0]]['name'], mm[piece['door'][2]]['name'])},
                    'why': piece['why'], 'members': sorted(keys[m] for m in piece['rooms']),
                    **({'said': True} if piece.get('said') else {}),
                    **({'left': sorted(keys[m] for m in piece['left'])} if piece.get('left') else {})} for piece in placement.pieces],
        'entries': [landing(row, placement, by_key, mm, kind) for kind in ('anchors', 'checks') for row in area.get(kind, [])],
    }
    if anchor is not None and 'id' in anchor:
        numbers['anchor'] = anchor['id']
    if also:
        numbers['also'] = sorted(keys[m] for m in also)
    if released:
        numbers['released'] = sorted(released)
    if held:
        numbers['held'] = held
    if said.get('rooms') == 'found':
        numbers['members'] = listed
    if said.get('cells'):
        # `place.cells: "whole"`: what the spread moved, and the rooms still under a cell (none, or nothing is written).
        numbers['cells'] = said['cells']
        numbers['spread'] = [{'axis': 'east' if row['axis'] == 0 else 'north', 'by': number(row['by']),
                              'rooms': [keys[m] for m in row['rooms']],
                              'names': ', '.join(sorted({mm[m]['name'] for m in row['rooms']})[:4])} for row in placement.spread_rows]
        numbers['spread_rooms'] = len(placement.spread_by)
        numbers['snapped'] = [{'rooms': [keys[m] for m in row['rooms']], 'by': [number(row['by'][0]), number(row['by'][1])],
                               'stair': '%s -> %s' % (mm[row['from']]['name'], mm[row['to']]['name']),
                               'names': ', '.join(sorted({mm[m]['name'] for m in row['rooms']})[:4])} for row in placement.snapped]
        numbers['cut'] = [keys[m] for m in placement.members if placement.rect[m][2] < 1 - EPS or placement.rect[m][3] < 1 - EPS]
    if said.get('inside'):
        numbers['inside'] = said['inside']
    slanted =[named(row) for row in exits if row['kind'] == 'slanted']
    if slanted:
        numbers['slanted'] = slanted
    # The exits the game draws as a line (FarWays.line(), ported in Placement.line()). With `place.lines: "none"`
    # the area promises there are none but those it lists in `place.lines_kept`, each with its reason.
    # A jump to another storey of the space is a stub, no line (FarWays): the room's own stair, shaft or doorway.
    kept = {(row['from'], row['exit']): row.get('why', '') for row in said.get('lines_kept', [])}
    numbers['lines'] = [dict(named(row), **({'kept': kept[(keys[row['from']], row['exit'])]} if (keys[row['from']], row['exit']) in kept
                                            else {'why': placement.why(row['from'], row['exit'], row['to'])} if said.get('lines') else {}))
                        for row in exits if row['line']]
    stubs = [dict(named(row), why=placement.why(row['from'], row['exit'], row['to'])) for row in exits if row['stub']]
    if stubs:
        numbers['stubs'] = stubs
    if said.get('lines'):
        numbers['lines_rule'] = said['lines']
        numbers['lines_unkept'] = sum(1 for row in numbers['lines'] if 'kept' not in row)
        stale = sorted(k for k in kept if k not in {(row['from'], row['exit']) for row in numbers['lines']})
        if stale:
            raise SystemExit('%s: place.lines_kept names an exit that is no line (any more): %s' % (name, stale))
    if placement.stretched:
        numbers['stretched'] = [{'room': keys[m], 'name': mm[m]['name'], 'cells': [number(placement.rect[m][2]), number(placement.rect[m][3])],
                                 'by': [{'cells': number(row['by']), 'side': SIDE[row['side']], 'to': keys[row['to']],
                                         **({'how': row['how']} if 'how' in row else {})} for row in rows]}
                                for m, rows in sorted(placement.stretched.items(), key=lambda item: keys[item[0]])]
    if placement.bent:
        numbers['bent'] = [{'from': keys[row['from']], 'exit': row['exit'], 'to': keys[row['to']], 'by': row['by'],
                            'names': '%s -> %s' % (mm[row['from']]['name'], mm[row['to']]['name']), 'how': row['how'],
                            'rooms': sorted(keys[m] for m in row['rooms'])} for row in placement.bent]
    numbers.update(look_numbers)
    # What only an area that says them has: the table, and the columns with the room each stands over.
    if table:
        numbers['storey_table'] = {str(z): table[z] - table[str(placement.z_ref)] + placement.ground for z in sorted(table, key=int)}
    if stated:
        numbers['heights'] = 'stated'
    if said.get('slopes'):
        numbers['sunk'] = sum(1 for m in placement.members if placement.elevation[m] < -EPS)
        numbers['slopes'] = [{'rooms': len(row['rooms']), 'from': row['from'] + placement.ground, 'to': row['to'] + placement.ground,
                              'elevation': number(row['elevation']), 'exits': row['gain'],
                              'names': ', '.join(sorted({mm[m]['name'] for m in row['rooms']})[:4]),
                              'members': sorted(keys[m] for m in row['rooms'])} for row in placement.slopes]
    elif any(placement.elevation[m] < -EPS for m in placement.members):
        # A room under its storey's floor that is not a slope: a `place.runs` ledge (14) sinks rooms. Counted
        # here too, so that `raised` + `sunk` is every room off its storey, as the areas smoke holds it.
        numbers['sunk'] = sum(1 for m in placement.members if placement.elevation[m] < -EPS)
    if placement.ran:
        numbers['runs'] = [{'from': keys[row['from']], 'exit': row['exit'], 'to': keys[row['to']], 'bearing': SIDE[row['bearing']],
                            'bearing_by': row['bearing_by'], 'moved': 'the rooms behind the way' if row['behind'] else 'the rest of the space, the other way',
                            'rooms': len(row['rooms']), 'by': [number(v) for v in row['by']],
                            'names': '%s -> %s' % (mm[row['from']]['name'], mm[row['to']]['name']),
                            **({'rise': number(row['rise'])} if 'rise' in row else {}),
                            **({'ledge': ledges[(row['from'], row['exit'])]} if (row['from'], row['exit']) in ledges else {}),
                            **({'why': row['why']} if row['why'] else {})} for row in placement.ran]
        numbers['elevations'] = [number(min(placement.elevation.values())), number(max(placement.elevation.values()))]
    if placement.columns:
        numbers['leans'] = [{'room': keys[row['room']], 'from': keys[row['from']], 'side': SIDE[row['side']], 'storey': row['storey'] + placement.ground,
                             'taken_by': keys[row['taken_by']] if row['taken_by'] is not None else None,
                             'names': '%s -> %s%s' % (mm[row['from']]['name'], mm[row['room']]['name'],
                                                      ', %s in its column' % mm[row['taken_by']]['name'] if row['taken_by'] is not None else '')}
                            for row in placement.leans]
        numbers['in_columns'] = tally['column']
        # `way` of a column: what its stair is (WayShape.KINDS), said for every room of it, so that a stair of rooms
        # alike reads as one stairwell where it passes a floor (Moria's Endless Stair: a winding stair).
        for row, chain in zip(said['columns'], placement.columns):
            if row.get('way'):
                for m in chain:
                    ways = {SIDE[d]: row['way'] for d in ('u', 'd') if mm[m]['exs'].get(d)}
                    if ways:
                        rooms[keys[m]]['ways'] = ways
        numbers['columns'] = [{'from': row['from'], 'exit': row['exit'], 'to': row['to'], 'rooms': [keys[m] for m in chain],
                               'storeys': [placement.point[chain[0]][2] + placement.ground, placement.point[chain[-1]][2] + placement.ground]}
                              for row, chain in zip(said['columns'], placement.columns)]
    spaces = {space: entry}
    # The spaces the area's rooms leave (`place.leaves`): each is still laid out with them, so that the rooms left in
    # it, which are not the area's, stand where they stood.
    # One the area's space stands inside ({"inside": true}) names it as the space that took its rooms (`taken_by`): the
    # client counts those, and not the rooms of the other spaces nested in it, which hold theirs with the area or without.
    for row in said.get('leaves', []):
        left = row if isinstance(row, str) else row['space']
        spaces[left] = {'layout': LAYOUT_NAMED,
                        'note': ("pandora:%s: the area %s takes rooms of this space into %s (tools/pandora_place.py, place.leaves); "
                                 "it is still laid out, boxed and fitted with every room it names, so that the rooms left in it, "
                                 "which are not the area's, stand where they stood" % (SOURCE, name, space))}
        if isinstance(row, dict) and row.get('inside'):
            spaces[left]['taken_by'] = [space] + ([inner] if placement.nested else [])
            spaces[left]['note'] += ("; %s stands inside it, so it counts the rooms that space took (taken_by) and not those of the other "
                                     "spaces inside it%s" % (space, '. ' + row['why'] if row.get('why') else ''))
    if said.get('leaves'):
        numbers['leaves'] = left_ids(said['leaves'])
    # The spaces fitted round the area's (`place.keeps`): each keeps the scale it has today. A space the area's rooms
    # also leave keeps its "named" layout beside the scale: one entry with both, and both notes.
    for row in said.get('keeps', []):
        note = ("pandora:%s: the area %s stands %s on other cells of the frame round it than the client's own layout "
                "of it did (tools/pandora_place.py, place.keeps); this space is fitted to the cells that one leaves, "
                "and keeps the scale it has without the area's entry, so that its rooms, which are not the area's, "
                "stand where they stood. %s" % (SOURCE, name, space, row['why']))
        left = spaces.get(row['space'], {})
        spaces[row['space']] = dict(left, scale=row['scale'], note='%s. %s' % (left['note'], note) if left else note)
    if said.get('keeps'):
        numbers['keeps'] = [{'space': row['space'], 'scale': row['scale']} for row in said['keeps']]
    # The spaces the area turns down (`place.rejects`): the rules find them among the area's rooms, and Pandora's layout
    # of those rooms replaces them.
    for row in said.get('rejects', []):
        spaces[row['space']] = {'state': 'rejected',
                                'note': ("pandora:%s: the client's rules find this space among rooms of the area %s, which %s holds and "
                                         "Pandora places; turned down so that Pandora's layout of them is drawn (tools/pandora_place.py, "
                                         "place.rejects). %s" % (SOURCE, name, space, row['why']))}
    if said.get('rejects'):
        numbers['rejects'] = [row['space'] for row in said['rejects']]
    if placement.nested:
        a, d, b = placement.nested['door']
        ways = [named(row) for row in exits if row['kind'] == 'crossing']
        inner_names = collections.Counter(mm[m]['name'] for m in placement.nested['rooms'])
        spaces[inner] = {
            'name': '%s: %s' % (title, min(inner_names, key=lambda n: (-inner_names[n], n))),
            'rooms': sorted(keys[m] for m in placement.nested['rooms']), 'display': 'portal', 'origin': ORIGIN, 'family': 'pandora',
            'anchor': {'room': keys[a], 'side': SIDE[d], 'to': keys[b]},
            'evidence': ("pandora:%s: %d rooms of the area %s that Pandora draws away from the rest because they do not fit there, and that "
                         "cannot stand at their %d doors at once: a space of their own inside %s, where Pandora draws them, so that "
                         "their doors are crossings and no lines (tools/pandora_place.py, place.lines)"
                         % (SOURCE, len(placement.nested['rooms']), name, len({frozenset((row['from'], row['to'])) for row in ways}), space))}
        spaces[inner].update(look_space)
        if said.get('icon'):
            spaces[inner]['icon'] = said['icon']
        numbers['nested'] = {'space': inner, 'rooms': len(placement.nested['rooms']), 'members': spaces[inner]['rooms'],
                             'door': {'from': keys[a], 'exit': d, 'to': keys[b], 'names': '%s -> %s' % (mm[a]['name'], mm[b]['name'])},
                             'crossings': ways}
    if placement.nest_refused:
        numbers['nest_refused'] = placement.nest_refused
    if placement.pulled:
        numbers['pulled'] = [{'room': keys[m], 'name': mm[m]['name'], 'cells': row['by'], 'side': SIDE[row['side']], 'to': keys[row['to']]}
                             for m, row in sorted(placement.pulled.items(), key=lambda item: keys[item[0]])]
    return spaces, rooms, numbers, placement


def landing(row, placement, by_key, mm, kind):
    """Where a way in lands: the room entered, its place and storey in the space, how far Pandora draws the step
    (cells east and north, storeys), and for a way across a side whether the cell beyond the room, on the side
    it is entered from, is free."""
    room = by_key[row['room']]
    x, y, s = placement.place(room)
    step = row.get('pd_step') or [0, 0, 0]
    storeys = sorted(placement.storeys())
    result = {'id': row['id'], 'check': kind == 'checks', 'from': row['from'], 'exit': row['exit'], 'room': row['room'],
              'names': '%s -> %s' % (mm[by_key[row['from']]]['name'], mm[room]['name']),
              'at': [number(x), number(y), s + placement.ground], 'storey': s + placement.ground,
              'pandora_step': {'cells': [step[0] / UNITS, step[1] / UNITS], 'storeys': step[2] / STEPS},
              'on_ground_storey': s == 0, 'on_top_storey': s == storeys[-1],
              'storeys_of_space': [storeys[0] + placement.ground, storeys[-1] + placement.ground]}
    if row['exit'] in STEP:
        side = BACK[row['exit']]        # the side of the room entered that the way back leaves by
        on_storey = [placement.place(m) for m in placement.members if placement.point[m][2] == s]
        edge = (max(p[0] for p in on_storey) if side == 'e' else min(p[0] for p in on_storey) if side == 'w'
                else max(p[1] for p in on_storey) if side == 'n' else min(p[1] for p in on_storey))
        result['gate_side'] = SIDE[side]
        result['gate_side_free'] = placement.clear((x + STEP[side][0], y + STEP[side][1], s))
        result['on_edge'] = abs((x if side in 'ew' else y) - edge) < 1 + EPS
        result['level'] = step[2] == 0 and abs(step[0]) <= UNITS and abs(step[1]) <= UNITS
    else:
        result['one_storey_under'] = step[2] == RISE[row['exit']] * STEPS and step[0] == 0 and step[1] == 0
    return result


def assemble(previous, name, spaces, rooms, numbers, head):
    """The whole layer with one area's section replaced: the other areas' spaces and rooms are kept."""
    data = {'_comment': COMMENT, 'schema': SCHEMA, 'world': 'mume', 'pandora': dict(head, areas={}),
            'terrain': {}, 'regions': {}, 'areas': {}, 'spaces': {}, 'rooms': {}}
    if previous:
        old = previous.get('pandora', {}).get('areas', {})
        gone = set()
        for other, meta in old.items():
            if other == name:
                gone.add(meta.get('space'))
                gone.add(meta.get('nested', {}).get('space'))
                gone.update(meta.get('leaves', []))
                gone.update(row['space'] for row in meta.get('keeps', []))
                gone.update(meta.get('rejects', []))
                continue
            data['pandora']['areas'][other] = meta
        for space, entry in previous.get('spaces', {}).items():
            if space not in gone:
                data['spaces'][space] = entry
        dropped = set()
        for space in gone:
            dropped |= set(previous.get('spaces', {}).get(space, {}).get('rooms', []))
        dropped |= set(old.get(name, {}).get('members', []))     # an area whose space entry lists no rooms (`place.rooms`)
        for key, entry in previous.get('rooms', {}).items():
            if key not in dropped:
                data['rooms'][key] = entry
    data['pandora']['areas'][name] = numbers
    data['spaces'].update(spaces)
    data['rooms'].update(rooms)
    return data


def text_of(data):
    """The layer as written: a line a room and a line a space, the keys sorted, so a diff reads room by room."""
    line = lambda value: json.dumps(value, ensure_ascii=False, sort_keys=True)
    out = ['{']
    out.append(' "_comment": [\n%s\n ],' % ',\n'.join('  ' + line(text) for text in data['_comment']))
    out.append(' "schema": %d,' % data['schema'])
    out.append(' "world": %s,' % line(data['world']))
    head = {k: v for k, v in data['pandora'].items() if k != 'areas'}
    out.append(' "pandora": {')
    for key in sorted(head):
        out.append('  %s: %s,' % (line(key), line(head[key])))
    out.append('  "areas": {')
    areas = data['pandora']['areas']
    for index, name in enumerate(sorted(areas)):
        out.append('   %s: {' % line(name))
        fields = sorted(areas[name])
        for at, field in enumerate(fields):
            value = areas[name][field]
            tail = ',' if at < len(fields) - 1 else ''
            if isinstance(value, list) and value and isinstance(value[0], (dict, list)):
                out.append('    %s: [\n%s\n    ]%s' % (line(field), ',\n'.join('     ' + line(row) for row in value), tail))
            else:
                out.append('    %s: %s%s' % (line(field), line(value), tail))
        out.append('   }%s' % (',' if index < len(areas) - 1 else ''))
    out.append('  }')
    out.append(' },')
    for group in ('terrain', 'regions', 'areas'):
        out.append(' %s: {},' % line(group))
    for group in ('spaces', 'rooms'):
        entries = data[group]
        order = sorted(entries)
        out.append(' %s: {' % line(group))
        for index, key in enumerate(order):
            out.append('  %s: %s%s' % (line(key), line(entries[key]), ',' if index < len(order) - 1 else ''))
        out.append(' }%s' % (',' if group == 'spaces' else ''))
    out.append('}')
    return '\n'.join(out) + '\n'


def report(name, numbers, placement, mm, keys):
    print('%s: space %s, o = (%d, %d), z_ref = %d, one Pandora z = %.2f units, the ground storey written as %d' % (
        name, numbers['space'], numbers['o'][0], numbers['o'][1], numbers['z_ref'], numbers['step'], numbers['ground_storey']))
    print('  rooms %d: %d placed by Pandora, %d interpolated, %d spread from a split%s' % (
        numbers['rooms'], numbers['from_pandora'], numbers['interpolated'], numbers['split'],
        ', %d in the columns the area says' % numbers['in_columns'] if 'in_columns' in numbers else ''))
    print('  storeys %d..%d, %d used: %s' % (numbers['storey_range'][0], numbers['storey_range'][1], len(numbers['storeys']),
                                           ', '.join('%s: %d' % (s, n) for s, n in numbers['storeys'].items())))
    print('  %d rooms off whole cells, %d smaller than a cell, %d raised half a storey%s%s' % (
        numbers['fractional'], numbers['sized'], numbers['raised'],
        ', %d sunk under their storey' % numbers['sunk'] if 'sunk' in numbers else '',
        ', %d stretched to meet a neighbour' % len(numbers['stretched']) if 'stretched' in numbers else ''))
    if 'floor' in numbers:
        print('  floor: %s' % numbers['floor'])
    if 'region' in numbers:
        print('  region %s for the %d rooms MMapper files under no area' % (numbers['region']['name'], numbers['region']['rooms']))
    for piece in numbers['pieces']:
        door = piece['door']
        print('  piece of %d rooms behind %s, %s: %s' % (
            piece['rooms'], door['names'], door['exit'],
            'moved (%+g, %+g) cells and %+d storeys as the area says: %s' % (tuple(piece['shift']) + (piece['why'],)) if piece.get('said')
            else 'moved (%+g, %+g) cells and %+d storeys to stand at its door, %s (%d rooms stay where Pandora draws them)' % (
                tuple(piece['shift']) + (piece['why'], len(piece['left']))) if piece.get('left')
            else 'moved (%+g, %+g) cells and %+d storeys to stand at its door' % tuple(piece['shift']) if piece['moved']
            else 'left where Pandora draws it: moved (%+g, %+g) cells and %+d storeys to its door, %s' % (
                piece['shift'][0], piece['shift'][1], piece['shift'][2], piece['why'])))
    print('  exits inside: %s' % ', '.join('%d %s' % (n, kind) for kind, n in numbers['exits'].items()))
    for row in numbers['long']:
        print('  long: %s, %s: %.1f cells, %+d storeys' % (row['names'], row['exit'], row['cells'], row['storeys']))
    for row in numbers['ramps']:
        print('  ramp: %s, %s' % (row['names'], row['exit']))
    for row in numbers.get('slanted', []):
        print('  slanted: %s, %s: %.1f cells aside, %+d storeys' % (row['names'], row['exit'], row['cells'], row['storeys']))
    for row in numbers.get('leans', []):
        print('  the column leans: %s, a cell %s on storey %d' % (row['names'], row['side'], row['storey']))
    for row in numbers.get('slopes', []):
        print('  slope: %d rooms (%s) written on storey %d, not %d, their floor %+.1f off it: %d exits more are a step' % (
            row['rooms'], row['names'], row['to'], row['from'], row['elevation'], row['exits']))
    for row in numbers.get('snapped', []):
        print('  snapped: %d rooms (%s) stand (%+g, %+g) cells from where Pandora draws them, over the foot of their stair (%s)' % (
            len(row['rooms']), row['names'], row['by'][0], row['by'][1], row['stair']))
    for row in numbers.get('spread', []):
        print('  spread: %d rooms (%s) stand %+g cells %s of where Pandora draws them against the entrance, so that no room is cut' % (
            len(row['rooms']), row['names'], row['by'], row['axis']))
    if 'cells' in numbers:
        print('  cells %s: %d rooms stand elsewhere than Pandora draws them against the entrance, %d rooms under a cell' % (
            numbers['cells'], numbers['spread_rooms'], len(numbers['cut'])))
    if 'held' in numbers:
        print("  %d rooms the space names and a space inside it holds: named, not placed" % len(numbers['held']))
    print('  exits the game draws as a line: %d%s' % (len(numbers['lines']), ' (place.lines: %s)' % numbers['lines_rule'] if 'lines_rule' in numbers else ''))
    for row in numbers['lines']:
        print('  line: %s, %s: %.1f cells, %+d storeys%s' % (row['names'], row['exit'], row['cells'], row['storeys'],
                                                            '; kept: %s' % row['kept'] if 'kept' in row else '; ' + row['why'] if 'why' in row else ''))
    print('  a stair or a doorway and no line (a way to another storey): %d' % len(numbers.get('stubs', [])))
    for row in numbers.get('stubs', []):
        print('  stub: %s, %s: %s' % (row['names'], row['exit'], row['why']))
    for row in numbers.get('pulled', []):
        print('  pulled: %s (%s) moved %g cells %s along its passage to stand at the way to %s' % (row['name'], row['room'], row['cells'], row['side'], row['to']))
    if 'nested' in numbers:
        nested = numbers['nested']
        print('  a space inside, %s: %d rooms, entered by %s, %s; %d crossing exits' % (
            nested['space'], nested['rooms'], nested['door']['names'], nested['door']['exit'], len(nested['crossings'])))
    if 'nest_refused' in numbers:
        print('  no space inside: %s' % numbers['nest_refused'])
    for row in numbers.get('stretched', []):
        print('  stretched: %s (%s) is %g by %g cells: %s' % (row['name'], row['room'], row['cells'][0], row['cells'][1], '; '.join(
            '%g %s to meet %s' % (by['cells'], by['side'], by['to']) for by in row['by'])))
    for row in numbers['derived']:
        print('  %s: %s (%s) at %s; %s' % (row['by'], row['name'], row['room'], row['at'], row['evidence']))
    for m in placement.members:
        x, y, w, h = placement.rect[m]
        if w < 1 - EPS or h < 1 - EPS:
            print('  sized: %s (%s) %.2f by %.2f at (%.3f, %.3f, %d)' % (mm[m]['name'], keys[m], w, h, x, y, placement.point[m][2] + placement.ground))
    for row in numbers['entries']:
        step = row['pandora_step']
        where = 'storey %d of %d..%d' % (row['storey'], row['storeys_of_space'][0], row['storeys_of_space'][1])
        if row['exit'] in STEP:
            extra = 'its %s side %s, %s the edge of its storey; Pandora draws the step %s' % (
                row['gate_side'], 'free' if row['gate_side_free'] else 'TAKEN', 'on' if row['on_edge'] else 'not on',
                'level' if row['level'] else 'long: (%+.1f, %+.1f) cells, %+.1f storeys' % (step['cells'][0], step['cells'][1], step['storeys']))
        else:
            extra = 'Pandora draws it (%+.1f, %+.1f) cells and %+.1f storeys from the room it is entered from%s' % (
                step['cells'][0], step['cells'][1], step['storeys'], '' if row['one_storey_under'] else ' (not one storey)')
        print('  %s%s %s, %s: lands at %s, %s; %s' % (row['id'], ' (check)' if row['check'] else '', row['names'], row['exit'],
                                                    row['at'], where, extra))
    print('  rooms sharing a place: %d%s' % (len(numbers['clashes']), ''.join('\n    %s %s' % tuple(pair) for pair in numbers['clashes'])))


# --- The self-test --------------------------------------------------------------------------------------------

def synthetic():
    """A made-up area: a hall of four rooms on Pandora's ground floor, a cellar stacked under one, a loft half a
    storey up beside another, two pens half a cell apart, a wing of two rooms Pandora draws far off and three
    storeys up behind a door, a room MMapper split in two, a room newer than Pandora between a pen and the
    barracks, and a room matched at medium. MMapper draws all of it flat on one sheet, 100 cells from where Pandora has it."""
    mm, pairs = {}, {}

    def room(i, name, x, y, exits, pd=None, at=None, conf='high', method='seed'):
        mm[i] = {'name': name, 'x': x, 'y': y, 'z': 0, 'area': 'Testtown', 'exs': {d: [t] for d, t in exits.items()}, 'xf': {}}
        if pd is not None:
            pairs[i] = {'pd': pd, 'conf': conf, 'method': method, 'pd_at': list(at)}

    room(1, 'Hall West', 100, 50, {'e': 2, 'd': 5}, 501, (0, 0, -10))
    room(2, 'Hall', 101, 50, {'w': 1, 'e': 3, 'n': 6, 's': 7}, 502, (2, 0, -10))
    room(3, 'Hall East', 102, 50, {'w': 2, 'e': 4, 'n': 12}, 503, (4, 0, -10))
    room(4, 'Gate', 103, 50, {'w': 3, 'e': 10, 's': 14}, 504, (6, 0, -10))
    room(5, 'Cellar', 100, 49, {'u': 1}, 505, (0, 0, -12))                 # MMapper draws it beside; Pandora under
    room(6, 'Loft', 101, 51, {'s': 2}, 506, (2, 2, -9))                    # an odd z: half a storey up
    room(7, 'Pen', 101, 49, {'n': 2, 'e': 8}, 507, (2, -2, -10))
    room(8, 'Pen', 102, 49, {'w': 7, 'e': 9}, 508, (3, -2, -10))           # half a cell from its twin
    room(9, 'New Pen', 103, 49, {'w': 8}, None)                            # newer than Pandora
    room(10, 'Wing', 104, 50, {'w': 4, 'e': 11}, 510, (-40, 20, -4))       # far off and three storeys up
    room(11, 'Wing East', 105, 50, {'w': 10, 'e': 13}, 511, (-38, 20, -4))
    room(13, 'Wing End', 106, 50, {'w': 11}, 511, (-38, 20, -4), method='split')
    room(12, 'Store', 102, 51, {'s': 3}, 512, (4, 4, -10), conf='medium', method='vote')   # Pandora: a cell further
    room(14, 'Barracks', 104, 49, {'n': 4}, 514, (6, -2, -10))             # a cell and a half east of the second pen
    return mm, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], pairs


def selftest():
    failures = []

    def expect(condition, text):
        if not condition:
            failures.append(text)
        print('  %s %s' % ('ok  ' if condition else 'FAIL', text))

    mm, members, pairs = synthetic()
    p = Placement(mm, members, pairs, entrance=4)
    at = lambda m, of=None: tuple(round(v, 3) for v in (of or p).place(m))
    size = lambda m, of=None: tuple(round(v, 3) for v in (of or p).rect[m][2:])
    expect(p.o == (-200, -100) and p.z_ref == -10 and p.ground == 0, 'o is the most common pd - 2 mm, z_ref the most common z: %s, %s' % (p.o, p.z_ref))
    expect(at(2) == (101.0, 50.0, 0) and at(4) == (103.0, 50.0, 0), "the hall keeps MMapper's cells on the ground storey")
    expect(at(5) == (100.0, 50.0, -1), 'the cellar stands under the room its way up leads to: %s' % (at(5),))
    expect(at(6) == (101.0, 51.0, 0) and abs(p.elevation[6] - 2.3) < 1e-9, 'an odd z is half a storey of elevation, not a storey')
    expect(at(7) == (100.875, 49.0, 0) and size(7) == (0.75, 1.0) and at(8)[0] == 101.5 and size(8) == (0.5, 1.0),
           'pens half a cell apart are cut half way between them and keep their depth: %s %s, %s %s' % (at(7), size(7), at(8), size(8)))
    expect(p.how[9]['by'] == 'interpolated' and at(9) == (102.125, 49.0, 0) and size(9) == (0.75, 1.0),
           'a room newer than Pandora stands half a cell along the exit, cut in: %s %s' % (at(9), size(9)))
    expect(abs(p.rect[8][0] + p.rect[8][2] / 2 - (p.rect[9][0] - p.rect[9][2] / 2)) < 1e-9
           and abs(p.rect[7][0] + p.rect[7][2] / 2 - (p.rect[8][0] - p.rect[8][2] / 2)) < 1e-9, 'the cut rooms leave no gap between them')
    expect(len(p.pieces) == 1 and p.pieces[0]['moved'] and p.pieces[0]['shift'] == (24.0, -10.0, -3) and at(10) == (104.0, 50.0, 0),
           'the wing Pandora draws far off stands beside its door, as a whole: %s, %s' % (at(10), at(11)))
    expect(at(11) == (105.0, 50.0, 0) and p.how[13]['by'] == 'split' and at(13) == (106.0, 50.0, 0),
           "and the room MMapper split is spread by MMapper's offset from the one that keeps Pandora's place: %s" % (at(13),))
    expect(p.how[12]['by'] == 'interpolated' and at(12) == (102.0, 51.0, 0),
           "a room matched at medium is derived from its neighbour, not taken from Pandora's (102, 52): %s" % (at(12),))
    expect(not p.clashes(), 'no two rooms share a place: %s' % p.clashes())
    kinds = collections.Counter(row['kind'] for row in p.exits())
    expect(kinds['long'] == 0 and kinds['stacked'] == 2 and kinds['beside'] == len(p.exits()) - 2, 'every exit is a step: %s' % dict(kinds))
    v = Placement(mm, members, pairs, entrance=4, pieces='verbatim')
    long_ways = sorted((row['from'], row['exit']) for row in v.exits() if row['kind'] == 'long')
    expect(at(10, v) == (80.0, 60.0, 3) and long_ways == [(4, 'e'), (10, 'w')] and not v.pieces,
           'verbatim, the wing stays where Pandora draws it, three storeys up, and its door is listed long: %s' % long_ways)
    # A piece that would stand in rooms of the body stays where Pandora draws it.
    mm2, members2, pairs2 = synthetic()
    way = [(20, 'Way Out', 103, 51, {'w': 12, 'e': 21}, (6, 2)), (21, 'Way Round', 104, 51, {'w': 20, 'e': 22}, (8, 2)),
           (22, 'Way Back', 105, 51, {'w': 21, 's': 23}, (10, 2)), (23, 'In the Way', 105, 50, {'n': 22}, (10, 0))]
    for i, name, x, y, exits, (px, py) in way:
        mm2[i] = {'name': name, 'x': x, 'y': y, 'z': 0, 'area': 'Testtown', 'exs': {d: [t] for d, t in exits.items()}, 'xf': {}}
        pairs2[i] = {'pd': 500 + i, 'conf': 'high', 'method': 'seed', 'pd_at': [px, py, -10]}
    mm2[12]['exs']['e'] = [20]
    q = Placement(mm2, members2 + [20, 21, 22, 23], pairs2, entrance=4)
    expect(len(q.pieces) == 1 and not q.pieces[0]['moved'] and 'In the Way' in q.pieces[0]['why'] and at(10, q) == (80.0, 60.0, 3),
           'a piece that would stand in a room of the rest is left where Pandora draws it: %s' % q.pieces[0]['why'])
    # Two rooms on one Pandora spot: the first keeps it.
    mm3, members3, pairs3 = synthetic()
    pairs3[3] = dict(pairs3[3], pd_at=[2, 0, -10])
    r = Placement(mm3, members3, pairs3, entrance=4)
    expect(r.how[2]['by'] == 'pandora' and r.how[3]['by'] == 'interpolated' and at(3, r) == (102.0, 50.0, 0) and not r.clashes(),
           'two rooms on one spot: the first keeps it, the other is derived from a neighbour: %s' % (at(3, r),))
    # A stair that leans is no door to a piece: the deep hangs on the hall by a way up drawn a cell aside and a
    # storey over. It is one part with the hall, and it is not moved.
    mm5, members5, pairs5 = synthetic()
    mm5[30] = {'name': 'Deep', 'x': 99, 'y': 49, 'z': 0, 'area': 'Testtown', 'exs': {'u': [1]}, 'xf': {}}
    pairs5[30] = {'pd': 530, 'conf': 'high', 'method': 'seed', 'pd_at': [-2, 0, -12]}
    # A room newer than Pandora with a way up into the hall, whose cell under it the cellar has: a cell aside.
    mm5[32] = {'name': 'Pit', 'x': 100, 'y': 48, 'z': 0, 'area': 'Testtown', 'exs': {'u': [1]}, 'xf': {}}
    # And a room of the space that is not the area's: the yard before the gate.
    mm5[33] = {'name': 'Yard', 'x': 0, 'y': 0, 'z': 0, 'area': 'Outside', 'exs': {'s': [4]}, 'xf': {}}
    mm5[4]['exs']['n'] = [33]
    t = Placement(mm5, members5 + [30, 32], pairs5, entrance=33, also=[33])
    slanted = sorted((row['from'], row['exit']) for row in t.exits() if row['kind'] == 'slanted')
    expect(at(30, t) == (99.0, 50.0, -1) and (30, 'u') in slanted and len(t.pieces) == 1 and 30 not in t.pieces[0]['rooms'],
           'a way up drawn a cell aside and a storey over is slanted, and cuts no piece off: %s' % slanted)
    expect(t.how[32]['by'] == 'interpolated' and at(32, t) == (100.0, 49.0, -1) and (32, 'u') in slanted,
           'a room derived by a way up whose cell under it is taken stands a storey under, a cell aside: %s' % (at(32, t),))
    expect(t.how[33]['by'] == 'interpolated' and at(33, t) == (103.0, 51.0, 0) and 'not of the area' in t.how[33]['why']
           and t.members[-1] == 33 and at(10, t) == (104.0, 50.0, 0),
           "a room of the space that is not the area's is derived from its neighbour, and the pieces are found from it: %s" % (at(33, t),))
    # A move the area says: the pens behind the hall's south exit, two cells further south, and the exit long.
    s5 = Placement(mm, members, pairs, entrance=4, moves=[(2, 's', 7, (0, -2, 0), 'room for a new cell')])
    expect(at(7, s5) == (100.875, 47.0, 0) and at(9, s5) == (102.5, 47.0, 0) and at(14, s5) == (103.0, 49.0, 0)
           and s5.pieces[-1].get('said') and sorted(s5.pieces[-1]['rooms']) == [7, 8, 9]
           and (2, 's') in [(row['from'], row['exit']) for row in s5.exits() if row['kind'] == 'long'],
           'a move the area says takes the rooms behind the exit, and no others, and leaves the exit long: %s' % (at(7, s5),))
    # A move that says its rooms and keeps their height: the loft alone a storey up, as high as it stood.
    s6 = Placement(mm, members, pairs, entrance=4, moves=[(2, 'n', 6, (0, 0, 1), 'the loft on the storey over', [6], 'kept')])
    expect(s6.point[6][2] == 1 and abs(s6.elevation[6] + 2.3) < EPS and s6.point[2][2] == 0 and sorted(s6.pieces[-1]['rooms']) == [6],
           'a move that says its rooms moves those alone, and with its height kept the storey is taken from the elevation: %s, %s' % (s6.point[6], s6.elevation[6]))
    try:
        Placement(mm, members, pairs, entrance=4, moves=[(8, 'e', 9, (0, 0, 1), 'a derived room', [9], 'kept')])
        expect(False, 'a move that keeps the height of a room Pandora does not place is refused')
    except SystemExit:
        pass
    expect(anchor_of({'name': 't', 'place': {'anchor': {'room': 'mume:9', 'exit': 'e', 'to': 'mume:33'}}}, {})
           == {'from': 'mume:9', 'exit': 'e', 'room': 'mume:33'}, 'an anchor said outright is taken as it is')
    expect('draft' in refusal('t', {}, {'ok': True, 'kind': 'local_space', 'draft': True})
           and not refusal('t', {}, {'ok': True, 'kind': 'local_space', 'draft': True}, True), 'a draft is refused but for a dry run')
    # --- No exit drawn as a line (`place.lines: "none"`) ---
    def made(rows, lines='none', pieces='verbatim', entrance=1, **more):
        """A made-up area: rows of (id, name, MMapper cell, exits, Pandora x, y, z, terrain)."""
        rooms, found = {}, {}
        for i, name, exits, at, *rest in rows:
            rooms[i] = {'name': name, 'x': i, 'y': 0, 'z': 0, 'area': 'T', 'terrain': rest[0] if rest else 'CAVERN',
                        'exs': {d: [t] for d, t in exits.items()}, 'xf': {}}
            found[i] = {'pd': 900 + i, 'conf': 'high', 'method': 'seed', 'pd_at': list(at)}
        return Placement(rooms, [row[0] for row in rows], found, o=(0, 0), z_ref=0, entrance=entrance, pieces=pieces, lines=lines, **more)

    across = lambda rect, other, d: stands_across(rect, other, d)
    expect(across((0, 0, 1, 1), (1, 0, 1, 1), 'e') and not across((0, 0, 1, 1), (1, 0, 1, 1), 'w') and not across((0, 0, 1, 1), (1, 0, 1, 1), 'n')
           and across((0, 0, 1, 1), (1.015, 0, 1, 1), 'e') and not across((0, 0, 1, 1), (1.03, 0, 1, 1), 'e')
           and across((0, 0, 1, 1), (1, 0.75, 1, 1), 'e') and not across((0, 0, 1, 1), (1, 0.8, 1, 1), 'e')
           and across((0, 0, 1, 1), (0.625, 0.4, 0.25, 0.2), 'e') and across((0, 1.5, 1, 2), (1, 2, 1, 1), 'e'),
           'a room stands across a side as the client has it: within 0.02 of it, sharing a quarter of a cell or half the shorter side')
    tunnel = [(1, 'Hall', {'n': 2}, (0, 0, 0)), (2, 'A Low Tunnel', {'s': 1, 'n': 3}, (0, 2, 0)),
              (3, 'A Low Tunnel', {'s': 2, 'n': 4}, (0, 8, 0)), (4, 'Cell', {'s': 3}, (0, 10, 0))]
    plain = made(tunnel, lines=None)
    expect(sorted(plain.lines()) == [(2, 'n', 3), (3, 's', 2)] and not plain.stretched,
           'an exit between rooms three cells apart is one the game draws as a line, both ways: %s' % sorted(plain.lines()))
    long_ = made(tunnel)
    expect(not long_.lines() and long_.rect[2] == (0.0, 1.5, 1.0, 2.0) and long_.rect[3] == (0.0, 3.5, 1.0, 2.0) and sorted(long_.stretched) == [2, 3]
           and not long_.clashes() and all(row['kind'] == 'beside' for row in long_.exits()),
           'with place.lines "none" two tunnels in line are each made longer and meet half way: %s %s' % (long_.rect[2], long_.rect[3]))
    one = made([(1, 'Hall', {'n': 2}, (0, 0, 0)), (2, 'A Low Tunnel', {'s': 1, 'n': 3}, (0, 2, 0)), (3, 'Cell', {'s': 2}, (0, 8, 0))])
    expect(not one.lines() and one.rect[2] == (0.0, 2.0, 1.0, 3.0) and one.rect[3] == (0.0, 4.0, 1.0, 1.0),
           'a tunnel and a room that is none: the tunnel takes the whole gap: %s' % (one.rect[2],))
    far = made([(1, 'Hall', {'n': 2}, (0, 0, 0)), (2, 'A Low Tunnel', {'s': 1, 'n': 3}, (0, 2, 0)), (3, 'Cell', {'s': 2}, (0, 12, 0))])
    none = made([(1, 'Hall', {'n': 2}, (0, 0, 0)), (2, 'Den', {'s': 1, 'n': 3}, (0, 2, 0)), (3, 'Cell', {'s': 2}, (0, 8, 0))])
    stair = made([(1, 'Hall', {'n': 2}, (0, 0, 0)), (2, 'A Low Tunnel', {'s': 1, 'n': 3, 'd': 5}, (0, 2, 0)), (3, 'Cell', {'s': 2}, (0, 8, 0)),
                  (5, 'Pit', {'u': 2}, (0, 2, -2))])
    expect(len(far.lines()) == 2 and not far.stretched and len(none.lines()) == 2 and len(stair.lines()) == 2 and not stair.stretched,
           'no room is made longer than %g cells, none that is no passage, and none with a way up or down' % far.stretch_max)
    expect(far.nested is None and 'level door' in far.nest_refused,
           'and a room left behind a level door is no space inside, which would make the door a cut: %s' % far.nest_refused)
    # The end of a passage moved along it to stand at its way down, the passage as much longer.
    drop = [(1, 'Base', {'u': 2, 'n': 6}, (0, 0, 0)), (2, 'Rough Passageway', {'d': 1, 'n': 3}, (0, 0, 2), 'TUNNEL'),
            (3, 'Rough Passageway', {'s': 2, 'n': 4}, (0, 2, 2), 'TUNNEL'), (4, 'Cave', {'s': 3, 'd': 5}, (0, 4, 2)),
            (5, 'Pit', {'s': 6}, (0, 10, 0)), (6, 'Floor', {'s': 1, 'n': 5}, (0, 8, 0))]
    still = made(drop, lines=None)
    pulled = made(drop)
    expect((4, 'd', 5) in still.jumps() and (4, 'd', 5) in still.stubs() and (4, 'd', 5) not in still.lines()
           and not [row for row in pulled.jumps() if row[0] == 4] and pulled.place(4) == (0.0, 4.0, 1)
           and pulled.rect[3] == (0.0, 2.0, 1.0, 3.0) and pulled.pulled[4]['by'] == 2 and not pulled.clashes(),
           'the end of a passage is moved along it to stand a cell from over where its drop lands, and the passage is as much longer: %s %s'
           % (pulled.place(4), pulled.rect[3]))
    # A piece that would stand in another room moves without the rooms that would; they become a space inside.
    loop = [(1, 'Hall', {'e': 2, 'd': 5}, (0, 0, 0)), (2, 'Hall East', {'w': 1, 'd': 3}, (2, 0, 0)), (3, 'Vault', {'u': 2, 'd': 9}, (2, 0, -2)),
            (9, 'Deep', {'u': 3, 'w': 8}, (2, 0, -4)), (8, 'Deep Vault', {'e': 9}, (0, 0, -4)), (5, 'Stair Foot', {'u': 1, 'd': 6}, (20, 0, -2)),
            (6, 'Dig', {'u': 5, 'n': 7}, (20, 0, -4)), (7, 'Dig End', {'s': 6}, (20, 2, -4))]
    whole = made(loop, lines=None, pieces='beside')
    part = made(loop, pieces='beside')
    expect(not whole.pieces[0]['moved'] and whole.place(5) == (10.0, 0.0, -1) and len(whole.jumps()) == 2 and len(whole.stubs()) == 2 and not whole.lines(),
           'a piece that would stand in a room of the rest is left where Pandora draws it, its doors stairs with no line: %s' % whole.pieces[0]['why'])
    expect(part.pieces[0]['moved'] and part.pieces[0]['rooms'] == [5] and part.pieces[0]['left'] == [6, 7] and part.place(5) == (0.0, 0.0, -1)
           and part.place(6) == (10.0, 0.0, -2), 'with place.lines "none" it moves without the rooms that would, and they stay: %s' % part.pieces[0]['why'])
    expect(part.nested and part.nested['rooms'] == [6, 7] and part.nested['door'] == (5, 'd', 6) and not part.lines() and not part.clashes()
           and collections.Counter(row['kind'] for row in part.exits())['crossing'] == 2,
           'and the rooms left joined to the rest by lines only are a space inside, entered by the door nearest the entrance, their doors crossings: %s'
           % (part.nested and part.nested['door'],))
    expect('place.lines' in refusal('t', {'place': {'lines': 'few'}}, {'ok': True, 'kind': 'local_space'})
           and not refusal('t', {'place': {'lines': 'none'}}, {'ok': True, 'kind': 'local_space'}), 'place.lines is "none" or unsaid')
    # What the area says of the place as a whole: the floor on the space, the region on the rooms with no area.
    mm4 = {1: {'area': 'Testtown'}, 2: {'area': ''}, 3: {'area': ''}}
    keys4 = {1: 'mume:1', 2: 'mume:2', 3: 'mume:3'}
    look = stated_look({'floor': 'cave', 'region': 'test_caves'}, [1, 2, 3], mm4, keys4)
    expect(look == ({'floor': 'cave'}, {'mume:2': {'region': 'test_caves'}, 'mume:3': {'region': 'test_caves'}},
                    {'floor': 'cave', 'region': {'name': 'test_caves', 'rooms': 2}}),
           "the area's floor goes on the space, its region on the rooms MMapper files under no area: %s" % (look,))
    expect(stated_look({'space': 'x'}, [1, 2, 3], mm4, keys4) == ({}, {}, {}), 'an area that says neither writes neither')
    expect('place.floor' in refusal('t', {'place': {'floor': 'lawn'}}, {'ok': True, 'kind': 'local_space'})
           and not refusal('t', {'place': {'floor': 'cave'}}, {'ok': True, 'kind': 'local_space'}),
           'a floor that is none of %s is refused' % (FLOORS,))
    # The layer's text: the same in, the same out; another area's section kept.
    spaces = {'pandora:test': {'rooms': ['mume:1'], 'origin': ORIGIN}}
    rooms = {'mume:1': {'position': {'at': [1.0, 2.5, 0], 'frame': 'pandora:test', 'origin': ORIGIN, 'evidence': 'pandora:mume2015:1'}}}
    head = {'source': 'x', 'sha1': 'y', 'map': {'file': 'm', 'sha1': 'z'}, 'generated_by': 'tools/pandora_place.py'}
    first = assemble(None, 'test', spaces, rooms, {'space': 'pandora:test', 'long': [{'a': 1}]}, head)
    again = assemble(json.loads(text_of(first)), 'other', {'pandora:other': {'rooms': ['mume:2'], 'origin': ORIGIN}},
                     {'mume:2': {'position': {'at': [0.0, 0.0, 1], 'frame': 'pandora:other', 'origin': ORIGIN, 'evidence': 'e'}}},
                     {'space': 'pandora:other'}, head)
    expect(json.loads(text_of(first)) == first, 'the text written reads back as the data')
    expect(set(again['rooms']) == {'mume:1', 'mume:2'} and set(again['spaces']) == {'pandora:test', 'pandora:other'},
           "writing one area keeps the other's section")
    once = assemble(again, 'test', {'pandora:test': {'rooms': ['mume:3'], 'origin': ORIGIN}},
                    {'mume:3': rooms['mume:1']}, {'space': 'pandora:test'}, head)
    expect(set(once['rooms']) == {'mume:2', 'mume:3'}, "writing an area again drops the rooms it no longer holds")
    print('selftest: %s' % ('passed' if not failures else 'FAILED (%d)' % len(failures)))
    return failures


# The layers this tool wrote were retired 2026-10-24 (FEAT.109): their lines are the hand layer's
# (data/overlays/layout_hand.json); the files are kept as the record in data/world/readings/retired/. A run writes drafts
# (--draft --out=FILE) or checks the record (--check, --dry); it no longer writes either file.
RETIRED = os.path.join(ROOT, 'data/world/readings/retired/pandora.json')
RETIRED_WORDS = ('%s is retired (FEAT.109, 2026-10-24): once a source, its positions were applied into the hand layer; '
                 'write a draft with --draft --out=FILE, or --dry')


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path(),
                    help='the MMapper export; MUME_MAP names it for a machine')
    ap.add_argument('--match', default=os.path.join(ROOT, 'data/world/pandora_match.json'))
    ap.add_argument('--areas', default=os.path.join(ROOT, 'data/world/pandora_areas.json'))
    ap.add_argument('--out', default=RETIRED)
    ap.add_argument('--area')
    ap.add_argument('--pieces', choices=PIECES)
    ap.add_argument('--storeys', choices=STOREYS)
    ap.add_argument('--draft', action='store_true')
    ap.add_argument('--report', action='store_true')
    ap.add_argument('--selftest', action='store_true')
    ap.add_argument('--dry', action='store_true')
    ap.add_argument('--check', action='store_true')
    ap.add_argument('--place', help="a JSON file {field: value}: laid over the area's own `place` for this run, a null taking a field away. "
                                     "A VARIANT of a draft, shown beside it: only with --draft and an --out of its own, or --dry")
    a = ap.parse_args(argv)
    if a.selftest:
        return 1 if selftest() else 0
    if not a.area:
        ap.error('name an area with --area=<name>')
    for path in (a.map, a.match, a.areas):
        if not os.path.exists(path):
            print('missing %s' % path, file=sys.stderr)
            return 2
    if a.draft and not a.dry and os.path.abspath(a.out) == os.path.abspath(ap.get_default('out')):
        print('--draft: a draft is never written to the shipped layer; name a file with --out, or --dry', file=sys.stderr)
        return 1
    match, configs, mm, keys = load(a)
    cfg, area = configs.get(a.area), match['areas'].get(a.area)
    if a.place:
        if not a.draft or cfg is None:
            print('--place: a variant of a draft area, with --draft', file=sys.stderr)
            return 1
        with open(a.place, encoding='utf-8') as handle:
            over = json.load(handle)
        said = dict(cfg.get('place', {}))
        for field, value in over.items():
            if value is None:
                said.pop(field, None)
            elif not field.startswith('_'):
                said[field] = value
        cfg = dict(cfg, place=said)
    refused = refusal(a.area, cfg, area, a.draft)
    if refused:
        print(refused, file=sys.stderr)
        return 1
    spaces, rooms, numbers, placement = build(a.area, cfg, area, match, mm, keys, a.pieces, a.storeys)
    if a.place:
        numbers['variant'] = os.path.relpath(os.path.abspath(a.place), ROOT)
    if a.report:
        report(a.area, numbers, placement, mm, keys)
    head = {'generated_by': 'tools/pandora_place.py', 'source': match['source'], 'sha1': match['sha1'], 'map': match['map']}
    previous = None
    if os.path.exists(a.out):
        with open(a.out, encoding='utf-8') as handle:
            previous = json.load(handle)
    text = text_of(assemble(previous, a.area, spaces, rooms, numbers, head))
    print('%s: %d rooms, %d by Pandora, %d derived, storeys %d..%d, %d long exits, %d drawn as a line, %d sharing a place' % (
        a.area, numbers['rooms'], numbers['from_pandora'], numbers['rooms'] - numbers['from_pandora'],
        numbers['storey_range'][0], numbers['storey_range'][1], len(numbers['long']), len(numbers['lines']), len(numbers['clashes'])))
    if numbers.get('lines_unkept'):
        for row in numbers['lines']:
            if 'kept' not in row:
                print('%s: a line: %s, %s (%.1f cells, %+d storeys)' % (a.area, row['names'], row['exit'], row['cells'], row['storeys']), file=sys.stderr)
        print('%s: place.lines is "none", and %d exits inside are still drawn as a line: place the rooms so that they are '
              'not, or list each in place.lines_kept with its reason; nothing written' % (a.area, numbers['lines_unkept']), file=sys.stderr)
        return 1
    if numbers['clashes']:
        print('%s: rooms share a place; nothing written' % a.area, file=sys.stderr)
        return 1
    if numbers.get('cut'):
        print('%s: place.cells is "whole", and %d rooms are still under a cell (%s); nothing written' % (
            a.area, len(numbers['cut']), ', '.join(numbers['cut'][:6])), file=sys.stderr)
        return 1
    if a.check:
        on_disk = open(a.out, encoding='utf-8').read() if os.path.exists(a.out) else ''
        if on_disk != text:
            print('%s is not what the tool writes: run tools/pandora_place.py --area=%s' % (a.out, a.area), file=sys.stderr)
            return 1
        return 0
    if not a.dry:
        if os.path.abspath(a.out) == os.path.abspath(RETIRED):
            print(RETIRED_WORDS % RETIRED, file=sys.stderr)
            return 1
        with open(a.out, 'w', encoding='utf-8') as handle:
            handle.write(text)
    return 0


if __name__ == '__main__':
    sys.exit(main())
