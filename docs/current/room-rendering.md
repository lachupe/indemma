---
status: current
checked: 2026-12-21
---
# Room rendering

How one room of the window is built: its sides (walls, banks, hedges, bands of growth and rock, faces and cliffs between
floors), its doors and their leaves, the lid over a building and the ceiling seen from inside. Where a room stands and
how large is in [map-layout.md](map-layout.md); its floor and the ground under it in [ground-and-ways.md](ground-and-ways.md).

## File map

| Path | Role |
|---|---|
| `src/runtime/rooms/map_room_view.gd` | `MapRoomView`: one room's build (`build_map_room()`), its faces and cliffs, cave and stone boundaries, town fronts |
| `src/runtime/rooms/room_sides.gd` | `RoomSides`: what stands on a side: `build_side()`, and `build_segments()` for a side built a piece at a time |
| `src/runtime/rooms/room_bands.gd` | `RoomBands`: what the room code asks about a closed side of open country: its facts and finer kind, the slope limits, the line's wander |
| `src/runtime/rooms/band_bodies.gd`, `native/band_body/` | `BandBodies`: whether the room tiles are unpacked in C++ (`NativeBands`) or GDScript, and how many plan workers |
| `src/runtime/rooms/room_hedges.gd`, `src/runtime/rooms/room_marks.gd` | Hedgerows and gates in them; the low mark along a steep side |
| `src/runtime/rooms/sea_cliffs.gd` | `SeaCliffs`: a cliff top's open side onto the sea, a face of rock down into the water |
| `src/runtime/rooms/room_doors.gd` | `RoomDoors`: doorways cut in a side and every kind of leaf hung in them; swing |
| `src/runtime/rooms/door.gd` | `Door`: one leaf's hinge and swing state, kept on the leaf under the meta `door` |
| `src/runtime/rooms/way_looks/growth_look.gd` | `WayGrowthLook`: the tall flanks either side of a door through growth (WayObject's look) |
| `src/runtime/features/door_state.gd` | `DoorState`: opens and shuts the leaves of the body's room from MUME's Room.Info |
| `tools/found_gd/rooms/map_presentation.gd` | `MapPresentation`: what bounds a side (`boundary()`), door families, `door_look()` for outdoor doors |
| `src/runtime/rooms/cave_kit.gd`, `tools/found_gd/rooms/cave_rule.gd` | `CaveKit`: the modular wall pieces in two families, natural rock and worked stone; `CaveRule` chooses |
| `src/runtime/rooms/wall_pieces.gd`, `src/runtime/rooms/room_materials.gd`, `tools/found_gd/rooms/wall_kit_rule.gd` | Wall looks built in code (timber, rough stone, earth); the swap into a side; wall kits |
| `src/runtime/rooms/town_kit.gd` | `TownKit`: houses, fences and street things from the town pack (gitignored, installed) |
| `tools/found_gd/rooms/map_buildings.gd` | `MapBuildings`: which roofed rooms are one building, grouped by exits |
| `src/runtime/rooms/map_roof.gd` | `MapRoof`: the lid over a building, its covering, its fade |
| `src/runtime/rooms/room_ceiling.gd` | `RoomCeiling`: what is overhead seen from inside: rock, a vault, hewn rock, timber |
| `src/runtime/rooms/room_phases.gd` | `RoomPhases`: what a room's build costs the main thread, by phase |
| `data/overlays/readings_sides.json` | Generated: closed sides (`boundaries`) and `side_kinds` from the readings |
| `data/overlays/layout_hand.json`, user overlay | Hand `boundaries`, `door_looks`, `door_leaves`, `building`, `masonry`, `wall_kit` |

## A room's build

`MapWindow.make_view()` makes a `MapRoomView`. `build_map_room(catalogue, overlay, room_id, index)` builds it whole;
`begin_build()` and `build_next_piece()` build it in pieces over frames (`RoomLadder`).
`RoomPhases` names its phases in order:

| Phase | What runs |
|---|---|
| node | the view made, put in the tree and placed |
| plan | the room's facts read from its plan (`RoomPlans`), or worked out where it has none |
| facts | palette, roads, layout facts the build still reads itself |
| ground | `MapTerrain.build()`: the floor's facts on the view, the floor node and its material where the floor is drawn, what grows on it |
| steps | the floors across the sides, a tree's deck and trunk |
| side_facts, sides | per side: its pieces, what bounds it, its door; then the wall, hedge, rock or band, its face, its doorway |
| markers | the exit's marker and the grid's guide |
| tail | the plinth, a town's fronts and props, the lamp, a cave mouth's daylight |
| ways | ways up and down, their doors and markers |
| props | `PropLaying`, in steps |
| finish | bridge abutments, the unstretch, a miniature's labels, the rock layer, the ceiling |

Every piece is in the room's own frame (16 units across, ±8) and is drawn at the room's scale; a long or small room is
stretched from that frame (`RectIndex.size_basis()`).

## What bounds a side

`MapPresentation.boundary(catalogue, overlay, id, side)` answers for one side: `opening` (an exit leads across), `door`,
and `kind`, one of `stone`, `rock`, `hedge`, `fence`, `none` (`OverlaySchema.TOWN_EDGE_KINDS`). A side with no way out
is, by the room alone (`local_boundary()`): rock under rock, dressed stone indoors and in a town, rock in hills,
mountains and by rocky water, a hedge in open country. Read from both rooms, the higher of the two kinds wins
(`BOUNDARY_RANK`: none 0, fence 1, hedge 2, rock 3, stone 4), so the two copies agree. A hand's `boundaries` on either
room wins; an opening with no door is open unless a hand says otherwise.

**Shared walls.** A wall between two rooms is built by both, back to back, each kit piece facing its own room. The
window shows one copy (`MapWindow.update_owners()`, per piece on a long side), decided where the built rooms are known,
so a room at the window's edge shows its own wall. Between built rooms `shows_over()` picks: the smaller scale's copy
(but the larger room's where it is under a lid and no way joins them, `carries_roof()`), then a building's room over
one in the open, then the lower id. Two rules override it: against a bridge or deck the land room's wall shows where it
is a walled town or building side (`walled_against_deck()`), and no copy shows round a standing hobbit-house model
(`turf_walled()`, which depends on where the body is). The hidden copy is built all the same (FEAT.91: a third to a
half of the sides in a window; skipping it at build time was measured and set aside, see the task).

**Long and small rooms.** A side is built a piece at a time (`RoomSides.build_segments()`): each piece is the side of a
room of one cell standing where the piece is, against whoever stands across it, drawn as long as the piece and at the
room's scale. A side facing a miniature's rooms drawn smaller gets no band of world size: the place draws its own edge.

**Walls of stone and rock.** `CaveKit` has two families of the same pieces: natural rock for caves
and worked stone. Above ground a stone side is dressed masonry; only a cave is natural rock. A room's `masonry` (natural, worked, hewn) and `materials` choose the look; `WallPieces` builds the
looks the kits lack (upright boards, rough stone, packed earth) to the kit's module, and `RoomMaterials` swaps them in
place. A `wall_kit` (`WallKitRule`) puts a named set of pieces, such as the dwarven and elven walls, over its family.

**Town fronts.** A closed side of a CITY room carries the front of a building from the town kit (`TownKit`,
`build_frontage()`), standing against the wall: one, or two where the place has many buildings
(`MapPresentation.many_buildings()`); indoor rooms get indoor things instead. Without the pack the town is built in
dressed stone and the tests that need it skip. `TownKit` uses each model's middle detail level (`DETAIL` "LOD1") and
binds the pack's palette texture itself.

**A town closes its own sides** (FIX.530, decided by Fable 2026-11-15). A side with no way out of a town's room under the sky
(CITY: a street, a square, a yard, a gate room) is the town's wall (`Settlements.own_side()`, `TOWN_SIDE`, asked by
`MapPresentation.local_boundary()`), room-high as a building's (`KitFace.of()`, `built`); round an open place of the town
(`Settlements.open_place()`: a balcony, a terrace, a garden, a rampart, by the room's name) it is a waist-high one (`low`).
That wall is a default: a row on the side, or what the room across states, wins (`Settlements.merge_side()`). The side stays
open only for a reason the edge table records on the closure (`open_by`: waterfront, bridge, hand, sea, bank, palisade, lawn: a wood city's grass and wall tops, whose wall its own kit draws);
`EdgeTable.problems()` stops the edge bake on a town side with neither, and the side pass holds a side open (`unstated`) only
where the table says why. "Nothing closes a side under the sky unless something states it" (Fable E1) is the open country's
rule, where the land's course closes the side. An archway or portcullis the props layer stands on a way makes the way an
opening with its wall run (`EdgeRules.arch_named()`, the bake's R2), never an arch on open floor.

**Beside a town, and a wall under another room's way** (FIX.532, decided by Fable 2026-11-15). Exits decide passage beside a
town as anywhere else: the interface (`bake/side_pieces/side_city.py interface_keys()`, the sides along a town's footprint where nothing
is laid) is only a WAY's side inside a place (a frame's storey; the world's land is held back, `LAND_HELD`, until the
`d_soft_closed` ceiling of `tests/doors_census_ratchet.json` moves by the user's word). A side with no exit there gets what closes it (its stated closure, a building's wall, the
land's course); the town's model stands inside its own cells and closes none of its neighbours' sides. A kit wall of a side
with no exit stands whole from corner to corner (`bake/side_pieces/side_kits.py lay()`): it is opened only for the way of a room drawn on
its own rectangle on its floor (`side_small.same_place()`, two rooms the layout draws as one place; the header's `twin_ways`).
Any other way across its line (a one-face way of the room beside it that leads elsewhere, a way a storey below, a room the
layout drew on another's way) is the layout's fault, listed in the header's `over_ways`, never a hole in the wall; T3 does
not count the wall's pieces in those ways. `bake/tools/place_walls_census.py` counts every side with no exit of every place (a
town, another space, a building's room on the land) by what closes it, and `tests/test_place_walls.py` holds the wrong
buckets (`tests/place_walls_ratchet.json`, each only falls).

**Walls in two layers: a building's wall and the town's one ring** (FIX.535, decided by Fable 2026-11-15; the user: "Each building must
have walls. City walls are additional, around the whole city. Higher, different. Not in every room - piers, sea, may be ruined walls
stuff like that needs to be extracted from the room description. When looking at miniature from the outside, this are the walls that
define it's exits outside too"; and of the village palisade: "Base it on it, if it fits, or replace with new solution everywhere. This
should be a system"). Layer 1 is a room's own wall: a side with no exit of a building's room, or a street's side inside the town, is its
kit's wall from corner to corner (`bake/side_pieces/side_kits.py`; FIX.530, FIX.532). Layer 2 is the ring, owned by `bake/side_pieces/city_ring.py` alone:
`towns()` names the towns (a frame or an area of the land with 4 or more CITY rooms under the sky, or a palisaded settlement) and each
ring's one kind (a hand's word, the edge table's palisade ring, the area's stated `town_edge`, then a wall or a palisade named in the
rooms' words; a town whose words name none has no ring); `plan()` finds the outline, the sides past which the ground is outside the
town's rooms (flooded from the border, so a yard the town encloses is inside), and the exceptions, each from the room's words or the
edge table's stated facts (a pier's, quay's or ship's room, the sea or the water named on that side, a side open by `open_by`, water on
the line, a way into a place of the town); `lay()` stands the kind's modules 2.2 out of the outline (clear of a roof's eaves) (stone 6 m, or the wall and tower of the drawn gem's
curtain kit at its height when that kit's wall is not the ring's stone module, as Fornost's pale ashlar at 4.5 m; a ruin where the
words say the wall is broken; the village palisade, also on a stone ring side whose way's leaf is `palisade_gate`), the runs meeting
where the ring turns outwards, a tower there on a stone ring, a gate where the town's way leaves (the course's own opening, a palisaded
settlement's own gate, the ring_gates town gate of a palisade-gate leaf, the kit's gate piece where the portal piece is `gate`, or the
gate tower of a side that
`bake/shared/gate_tower.py` `GATES` names: Tharbad's north gate, MAPEDIT.1522), any other way's corridor left clear. A gate tower stands at
its model's own size (30.83 wide, 23.94 deep, 17.5 high) with its passage along the way. Its middle lies `gate_tower.SEAT` = 10.17 m behind the
gate's line, in the room that holds it: that room stands one cell out before the town's wall, so the wall's line is a cell less 2.2 m
(`grid.RING_OUT`) behind the gate, and SEAT is that less the wall's inner half to its deepest face (0.5) and the stub's half where it is
thinnest (3.13), so the stubs bite the wall at every height. The gate and its leaves stay on the side's line, 1.8 m inside the outer mouth;
past 10.25 they would leave the vault. The wall ends in the tower's body (`covered()`), so no wall leads from the town out to the gate; every
other side the footprint crosses lays round it; no side piece stands on the gate's side, and a room outside the gate that is no room of the
town keeps no wall of its own. The timber leaves and the planks and bars round them are the way object's (`WayObject.TowerGate`) and hang on
the face of the room that holds the tower, so Discovery shows tower and gate together. Props and figures of every room under it keep out of
its two legs (`KeptClear.tower_legs()`). Seen from outside it is the whole tower, solid, and see-through only while the character stands in a
stub, the camera is in it, or it stands between the camera and the character. While the character stands in its body (under it) it opens like a
house (ADR 0600, `SideKitDraw.fade_over()`): the whole tower is not drawn and its open form (`OPEN_FORMS`: front wall, back wall, the two side
masses with the passage's walls, the floor; `city_towers.OPEN_PARTS`, one GLB each at the tower's origin) stands at the same pose. Those parts
end at `city_towers.CUT` = 10.55 m, under a coping: above the vault's soffit (9.19) and the arch's ring of stones, so each arch still reads
whole, below the corbels and ledges, which are lid with the vault, the deck, the breastwork and the hut. A part is see-through only while it
stands between the camera and the character (the camera's see-through setting, as for house walls); the others stay solid, and the gate's
leaves and ironwork are the way object's and do not change. The lid is per tower model on a tile, not per tower: the world has one gate
tower. `GATES` names the room by its stable key; the edge step writes the room into the gate's record (`doorway.holds`)
and stops the bake when the game's map lacks the room or its door (`checks.gate_problems()`), and a gate in no stone ring is a T0 failure
of the side stage (`city_ring.towerless()`). The pieces
are the side's own: an open street's side gets the ring in place of FIX.530's room-high town wall, a building's keeps its wall with the
ring behind it; a way the city keeps has its flanks under `ring:town/<room>#n`. Deleted: the rectangle palisade ring
(`side_frames.ring_pieces()`), the stated town wall as the game's own builders' side (`side_city.own_keys()`'s wall branch,
`LowWallRun`'s `town_wall` and its tower). A hedge, fence or low-wall town keeps the course `side_compose.town_courses()` lays; the ring
counts it. A closed side with a balustrade of its kit (`side_kits.railed()`) gets that balustrade instead, no course and no such ring (`why` `rail`).
The low wall of an elven town (its rooms' people, `culture`) is no course of field stones but its own make, `house_parts/rivendell/garden-wall`: `side_compose.low_town_walls()` gives those sides that run,
and where the ring has a low-wall line of its own it stands the same model. Any other people's low wall is the drystone course. side_pieces.bin's header carries `ring` ({key: [kind, why no ring, gate, laid]}); `bake/tools/place_walls_census.py` holds it
(`ring_missing`, `ring_inner`, `ring_on_exception`, `gate_missing`, a miniature's `exit_bare`: 0 each, `tests/place_walls_ratchet.json`)
and `tests/test_city_ring.py` holds the rules and that no other file lays a town's wall. Since FIX.536 (the user, 2026-11-15: "It is in general always a ring, except for exceptions: piers, harbours, ferries, places where
descriptions literally state, that there is some opening and exit out") every town, village and camp has a ring: the words choose only
its kind, with a default by what the place is (a city and a dwarven place stone, a hobbit village and a farm a fence, an elven place
its low wall, any other village or camp a palisade); a hedge, fence or low-wall ring is the side pass's course of that kind on the
ring's line, behind buildings too; the exceptions are only a pier's, quay's, harbour's, ferry's or ship's room, a side open by a stated
reason and a side whose own sentence states a way out (the header's `ring_towns`, the census's `town_no_ring`).
A town's ring may state its courses in a hand row on its space: `ring_course` in `data/overlays/layout_hand.json`
(`bake/inputs/ring_course.py`) is a list of courses, each with the corner points of its stone wall and palisade line and its open sides, in the frame's cells, each
part with the reason quoted from the rooms, and any extra towers. A course is walked with the town on the right, so the way out is on the left; both
validators refuse the other way round. It closes, or says `open: true`: the wall then ends at the water or at a house, as each of the Grey Havens' two
cities does. A city's wall runs straight: a course follows the rooms' outline only where a gate or a room that names the wall
pins it, and level open ground lies between it and the rooms further in. `city_ring.py` lays that course in straight runs in place of the outline
round the rooms: each wall stands with its inner face on the course line and its thickness outward, towers stand outside the corners
where two wall runs meet and at the stated towers, the ashlar pieces are scaled evenly so their walk stands at `CITY_WALL_HEIGHT`
(bake/shared/grid.py) above the town floor, with the sink and the model's breastwork taken into account in `city_wall_scale()` and
towers higher in proportion (a model's walk is measured in its glb, `WALL_WALK` in `city_ring.py`); the kit's gate arch stands at its
kit size. A palisade part names its `assembly`, and a stone part may (without one it is the town's own wall kit), a row of the table `data/props/gate_assembly.json` (read by name by `bake/inputs/gate_assembly.py` alone, each row checked
strictly), which states the
wall (piece, run length, how runs are turned), joint and tower pieces, the gate's frame, towers and walkway, its opening and its two hung leaves. The wall runs from both ends of the part to the
gate's towers in whole runs at its own scale, the last run cut to length; where no way crosses, it runs through. A wall whose runs are turned
(`handed`: every other run mirrored, or mirrored right of the gate) or jointed is never cut: a side or a gate that whole runs do not fit stops the bake. A
mirrored run is the kit mesh `:m`. The assembly's `joint` piece stands before every so many joints, none within 3 m of a tower or a gate; its
`tower` stands on the wall's middle line at the outer corners (at the inner ones too with `corners` `all`), and at an open course's end, set inward by half its
width, unless the wall ends at a room. A tower the rooms name where the assembly gives none, as at an inner corner, is stated in the course's `towers`.
An upper room lays no rail on a side where such a wall tops out above its floor (`city_ring.rail_on_course_wall()`): the wall is its barrier. A covered way whose gate's gap one run cannot close stops the bake. A part whose line is
also the edge of another space names that space as `beyond`, and `city_ring.py` lays the same wall and gate in both spaces' own draws,
since the game draws one space at a time. A way through
the course is judged on each face's own room words by the existing secret rule (`door_look.described_openly()`, `way_sides` `cover`):
the wall across it stands as its found gate or opening with the wall closed above to full height, and a covered way gets its own cover
(`side_pieces.cover_of()`, `way_records` `face.cover`, `of` `ring`) while it is unknown. The closure above and the cover are the wall's
own model at the wall's one scale, cut to their place (`side_kits.cut_name()`, `WayObject.cut_to_window()`), never a piece scaled
apart in width, height and depth. Where the room at the way has a kit wall of its own with a gap there (3855), the gap is closed with
that kit's own wall behind the ring's cover (the cover's `bay`, `side_pieces.own_bays()`), so the inner wall shows no niche. The cover of a stone gate fills the wall's whole depth, flush with both its faces; the cover of a
palisade gate is one whole run of the same log wall, in line, height and depth with the runs beside it. Both faces of the
way carry the same cover in the same place while either is unfound. No tower, height or stone marks it, and found or with Discovery off the cover goes and
the arch and its opening show. A
stone course names its gate's face, its hinge and its opening and lays ONE frame: the way record has no `gate_towers` pair beside the
course's gate, both faces name the city's frame, and the leaf hangs in the city's gate, never in the fence of the frame across. A
palisade gate stands in both spaces: the way record carries its leaves as `leaf.hung` with a stand for each face, `WayObject.hang_own_gate()`
hangs both as the way's `Door` in the room the player is in, they turn into the town, and no way marker stands in the opening. Course pieces are anchored by `shown_with()` only to a town room a player reaches without a secret way (`course_reachable()`),
never to a room Discovery can hide or by a way's name. `city_ring.check_course()` stops the bake when a stated course crosses a
room, a home cell or a way. The ground inside the course and under its walls and towers to their whole depth belongs to the town:
`frame_land.make()` levels it at the town's floor with a short bank outside down to the land, open and dry, with grass and rubble
cover (`course_ground()`, `cover_ground()`), leaving rock and shell cells inside as they are. Where a way leaves through a gate of an assembly, the first row of
land points past the room's side, across the opening and under the arch, wears the gate room's own ground and not the town's grass
(`gate_strips()`). An open course encloses nothing: only the strip under its
wall and on both its sides is levelled, at the floor of the rooms beside it, never water; where it ends in the sea a stated rock of the coast
(`frame_sides_hand.json` `rocks`) is its foot. A course part stated `open` with a
`rise` is a cliff of that height: `course_cliffs()` raises the land outward from the foot of the rooms beside the whole stretch along a
wandering line, its ends run on past the course as rock falling at the slope of the cliff's back (`FACE_BACK`), which the client draws
as one slope; what that slope cannot bring to the ground before the first room beyond stands as one sheer face where the stretch ends, and the palisade
ends at it. A cave the shell draws under it keeps the hill whole while the ground is shown; while the cave's storey is shown the whole hill over it
is the shell's rock (`shell_plane()`, `FrameLandFile.kinds_on()`), so no land is drawn through the cave. An `open` part without `rise` leaves the land as it lies. In the space a palisade names as `beyond` the ground is
level under the wall and on both its sides at the floor of the rooms beside it (`beyond_ground()`). A town with no `ring_course` keeps its ring exactly as before.
A town may state a great hedge beside its dike: `hedge` in its space's `earthworks` (`bake/inputs/town_hedge.py`, FEAT.739; Bree alone has one): `height`,
`width`, the turf `bank` it stands on, the `gap` a way cuts in it, its models and its `lines` in the frame's cells. `hedge_ring.py` lays the models end to end along
a soft, slightly wandering curve through those points, their roots in the land, in ring keys of four, so the hedge shows and turns see-through before the
player as a town wall does. It leaves `gap` metres open where a way crosses it, within that way's two rooms. A side straight out of which it stands, with no room between
and at most `REACH` cells away, stays open: the great hedge closes it, no low hedge is laid. Garden hedges inside the town and every other town keep theirs.
Its stone and timber walls are open courses of `ring_course` with the assemblies `bree-east` and `bree-west`. The bank and the dike are dug after a course's level strip.
Not yet the ring's: the symbols a town or a
palisaded village is drawn as from outside (`CampOutside`, `PalisadeRing.stand()`).
A village takes care of its exits (`city_ring.village_ways()`): on a way shown openly into a village's outside, the face outside lays no
fence, wall or battlement where the way shows a village symbol that draws its own edge (`city_ring.symbol_draws_edge()`: the row of
`data/render/camp_outsides.json` for that space and icon, unless its `sides` is `none`). Where no such symbol stands (a hut, a path mark, a
waymark, a village without a row) the side is laid as any other. The face inside a fence or hedge village lays that course up to the
way's own width on both sides (`city_ring.village_course()`). A palisade's inner face is the ring's. Secret ways, doors to a room indoors, a building's own wall and a stone
town's gates stay as they are.

A village or camp seen from outside is composed per space in `data/render/camp_outsides.json`, which the client draws
and the side pass reads for the edges (FEAT.764): `pieces` (installed models, scaled evenly) and `houses` (designs of `data/house_kit/plain`), each with its spot and
turn on the footprint, -Z towards the way in. A row holds while the space's icon is the one it names. A `village` or `town`
way with no model and no row is one quiet kit house (`CampOutside.quiet_house()`), a hobbit hole in the Shire. The parts only
these rows use are built by `tools/house_lab/outside_parts.py`. The pieces of a row are one mesh per material (`MiniatureMeshes`).
Each is drawn from the coarsest of its own levels that lies within `MiniatureMeshes.UNSEEN` metres of the full mesh at the
miniature's size, and the coarser levels stay for the distance. The measured distances are in `data/render/miniature_levels.json`,
written by `python3 tools/house_lab/miniature_levels.py` after a piece or a row changes. A house of a row picks its level the same way.
Bending an outside to the land keeps its levels (`Placement.drape()`). It runs as a `DrapeJob`: the land, the taken room and
the mesh arrays are read, the new meshes are worked out from those alone, and applying hands them to the pieces. A settlement's
vertices take their height from the land grid (`BEND_CELL` apart); a marker or a stone ring reads the land under each. A village or camp whose land is too steep to bend
(`STEEP_SPAN`), or on whose footprint water or another room lies (`ModelFooting.taken_round()`; the rooms its own ways come
from do not count), is not bent (`SettlementHouses`). An installed village of one body loses its slab and stands its houses
upright. A composed row stands every piece and poured house as built, rigid, its edge and gates with them; only its flat
pieces, the paths, lie on the land. No house is left out: where the land under one is higher than `HIDES` of it, or one stands
in taken room, the whole village shrinks toward its front and slides along it to the part of the footprint that holds them
all, and never so small that a door half a house high is under half a figure (`SettlementHouses.FIGURE_HEIGHT`). Shrinking or sliding that
gains nothing is not done. Where no size fits, the houses show over the high side of their land and a warning says so.
Standing reads the land and the taken room once each, on a grid over the footprint (`SettlementHouses.Footprint`, nodes
`BEND_CELL` apart), and judges every size and shift from it, so water or a room thinner than that may pass between nodes.
The boxes of the bodies are found where the sheets are laid (`MiniatureMeshes`), and a mesh of one body is split into its
houses off the main thread before the room is stood (`OutsideDraft`, `KitWarmer.split_ready()`, which reads the arrays on
the main thread first). While playing, a village or town is draped over frames (`LocalSpaceRoot.lay_later()`): the reading is
stepped a few milliseconds a frame, the work runs on `Workers`, and the outside stays hidden until it is applied; then its
doors are adopted and its opening and dial mark recorded. A piece's arrays are read on the worker where they are at hand
(`GpuReadback.at_hand()`), else in the reading. On land that needs no bounding the worker names the spots its vertices stand
on, the main thread reads the land there in steps, and a second worker pass bends over it, so a gentle village follows the
land as any draped model does. Headless and scripted runs drape at once. The
installed pieces of a row draw at most 60,000 triangles,
its kit houses come on top, and a kit house's door opens on free ground.

A fence piece is narrower than it is tall or about square. A model of the fence family far longer than that would be pressed
into a smear on it, so `data/render/fence_stand_ins.json` names what the client draws in its place, for now only on sides in or
beside the places its `near_found_icons` names as the found layer has them (`SideDraw.stand_in_of()`).
The baked variant index does not change, and `tests/test_fence_stand_ins.py` holds every model of the family.
A village draws all its own sides. A row's `sides` says who draws them: `pieces` (the row's pieces marked `edge`, all round, of the kind
the place's inside shows), `model` (the installed model carries its own) or `none` (one house). A gate frame with a lintel (`opening_gate_frame_*`,
`orc_camp_gate_frame`) stands at each way in the map shows, taller than the edge and joined to it on both sides, with a leaf
standing open inward and a path leading in. The edge has no other opening. `tests/test_camp_outsides.py` compares the gated
sides of every row with the exits of the space's rooms; the spots themselves are written by hand.

## Closed sides of open country

A closed side under the sky is not masonry. The bake lays the land's growth or rock along a wandering line across the
edge (`bake/side_pieces/side_pieces.py`), never along the cell's straight edge, and `SideDraw` draws it. A hedgerow
(`RoomHedges.hedge_run()`) varies in shrubs; a steep side gets a low mark (`RoomMarks.lay_steep_mark()`).

Which of these a natural side lays is decided once (`SidePlan.decide()` from `RoomBorders.side_facts()`): nothing, the
land's border, a band, a town's fence run, a hedgerow or an inline bank or row of shrubs, with the stretch it lays.
`RoomBorders.lay_border()` draws it; a fence run, a hedgerow and an inline run go into one `BarrierBatch` (a MultiMesh a
mesh and material, the piece's shade its instance colour), laid into the window's `EdgeLayer` where the edge is shared.

`side_kinds` from `readings_sides.json` (`MapPresentation.side_style()`) name a finer kind of side: `cliff`, `crag`,
`scree`, `ruin_wall`, `thorns`, `brush`, `wood_edge`, `fence`, `bank`.
`railing` (a hand's only, with the balustrade it is made as in `make`) gives the side that balustrade.
`sea_edge` with a cliff is a `SeaCliffs` face: the side stays open, a ragged lip and a face of rock fall to the sea.

## Faces and cliffs between floors

Where two rooms side by side stand at different heights, the higher room builds a face down to the lower
(`RoomFaces.build_face()`, `lay_face()`), its foot following the ground beside it and its ends meeting the corners
(`RoomCliffs`). From a bank's height up, a face no way crosses is a cliff of faceted
rock (`build_cliff()`, `RoomFaces.face_look()`): columns that tone from the bank's rock to the land's own (`CLIFF_TONE` 5 to 10
units), lit as the land is from the north-west (`RELIEF_FROM`, `RELIEF_FILL`, `RELIEF_GAIN`), with waves and streaks
along the row. `RoomAttach.floor_shader()` picks `terrain_floor.gdshader`, or `terrain_floor_cut.gdshader` where the room cuts land away
(`land_sides`), for every terrain type (an uncut floor seen through over the character is a copy with `terrain_floor_over.gdshader`,
`Palette.faded()`, which follows its source's parameters): dry ground (0 to 3), the bed and bank of water, shallows and rapids (4 to 6, slot 0 the bed
by `FloorSlots.bed_material()`, `where.a` the shore margin that masks snow, ice and wet) and the sea bottom (7, `bottom_pebbles`).
The water itself is a sheet of `water_surface.gdshader` (`MapTerrain.build_floor_water()`): the floor's own mesh plus 0.04 for a room of water,
hidden until the room's `FloorPicture` settles and then reading the same shore texture as the floor (full water to the edge when the
picture has no row), and a storey up for the sea bottom. `RoomAttach.ground_material()` makes the floor's material. [ground-and-ways.md](ground-and-ways.md) has
the edges between floors and land. A floor the player never sees (the record's `hidden`, water on painted land, or a room under the
baked cave shell) gets no `TerrainSurface` node and no material: `RoomAttach.ground()` keeps its facts on the view (`floor_inputs`,
`floor_laid`, `floor_undrawn`, `floor_transform`), which swimming, footing, borders, hedges, the soil skirt and the floor-kind dressing
read, and `RoomAttach.set_floor_fact()` is the one writer of a fact after the build (dictionary and material together). A relief floor
keeps its mesh in the `floor_mesh` meta for heights; a flat `hidden` floor of a stored room has no mesh made (`RoomFill.ground_sink()`).

## Doors

The bake decides each door's opening, frame and leaf (`bake/edges/door_look.py`, `way_opening.py`, `way_sides.py`);
the client draws what the edge table says. Where the
wall is kit stone the arch already stands in it (`CaveKit` segments); elsewhere a frame of boxes stands in the gap. Every
leaf is sized to its clear opening, hinged on the inside of a jamb, and hung shut. `DoorState` opens
the body's room's leaves from Room.Info, and the room across's copy with them: a leaf swings `DOOR_SWING` (80°), a
DELAYED door slowly. It turns away from the character where both faces share its frame, and on a face whose wall is a thin
barrier with open ground behind (`WayObject.OPEN_BEHIND`: fence, hedgerow, drystone wall, palisade, ruin, no wall), unless
it is rock or growth that rolls or parts; elsewhere it swings into its own room (FIX.2437). A leaf is a `MeshInstance3D` named `DoorLeaf*` carrying a `Door` (`Door.of()`).

**Which face hangs it.** A way with one hinge hangs its leaf from the hinge face, in that room's view or on the front of
its unknown house. While neither shows it (the hinge room not yet known, or its leaf drawn only from inside its house) the
other face of the same frame hangs it, with Discovery on or off, so a door or gate never stands open for want of the room
behind it, and never twice. The ways decide this among themselves as they enter, leave, show and hide
(`WayObject.stands_in_for_hinge()`, `reseat()`), not from what is known; a secret way keeps its own rules (MAPEDIT.1768,
FIX.2460).

**A door secret from one room only.** With Discovery on and the way not found, the room it is secret from has the cover and the other room the leaf
(ADR 0504). Many leaves are built for both rooms (a slab as deep as the wall, a boulder, a bookcase on each face), so while the way is shut
and unfound `WayObject.keep_to_own_room()` keeps the leaf on its own side of the line between the rooms: it is set back as far as its own wall's
face allows, and what is still too deep is pressed flat at the line. From its own room its outline and front stay. Open, found or with
Discovery off it is the whole leaf again (FIX.1513).

A cover of growth or rock stands as high as the course beside the way: of the tallest closing piece on either side (never a tree) the lower one's
size is laid once more in the window (`tall_piece()` in `bake/side_pieces/side_pieces.py`). While the way is shut and unfound, a leaf any piece of
which stands higher or wider than what covers it, be that a course, a kit's wall or a model's (measured as drawn, with a tolerance of 0.05:
`WayObject.cover_reach()`), or behind a cover one can see through (a fence: `WayObject.seen_through()`) is not drawn while the player stands in the room it is secret from nor in a third room; it is tagged to its own room
(`InsideOnly.tag()`, read against the player's room `MapWindow.current`) and is drawn whole at its own height from its own room, its meshes never
changed in height. A leaf wholly within its cover is drawn for every room. The leaf's collider stays where it is. Found, open or with Discovery
off the leaf is as before (FIX.1517).

Whether a tagged, blinded or facing node shows is judged by `InsideOnly.follow()`: all of them when the player's room, the place stood in
or the roofs' state (`WindowRoofs.walls_state()`) changes, otherwise only those that asked for it. Tagging, blinding and coming back into
the tree ask by themselves; code that sets `visible` on such a node by other means calls `InsideOnly.look_again()` after it.

An entrance's frame in the side tiles (`side_frame.frame_pieces()`, roles `frame`, `lintel` and `mouth`) carries the way's tag in
`side_pieces.bin`'s `concealed_frames`: the bake writes each edge with a covered secret face and a frame, with the rooms that may see
the way. While Discovery is on and the way is not found (`DiscoveryPolicy.frame_concealed()`), `SideDraw` draws those pieces in a
holder tagged to those rooms (`InsideOnly.tag()`, read against the player's room `MapWindow.current`), so the room the gate is secret
from and a third room see the fence run through without posts; the room that may see the gate keeps them. Found or with Discovery off
the frame stands from every room as before. The gate a town's ring course stands in a covered way (arch, palisade gate) is named in the
header's `frame_ways` ({the piece's key: the way's row}); `SideKitDraw` tags its holder with the way, so it is hidden from every room
until the way is known. The cover stones span the gap between the course's standing pieces either side of the frame,
past the window where the posts stood and filled to the edge (`covered_span()`, `course_stones()`), so the cover closes the gap while
the way is shut and unfound and the leaf closes it when shown. A gate opened from the room that may see it before it is found has the
cover gone and the leaf standing open while its posts stay hidden from the room it is secret from and from a third room, so a third
room sees the leaf without posts (FIX.1519).

**By name.** `MapPresentation.door_family(name)` reads the door's keyword into a family: a
piece of the wall (wall, panel, slab, plaque, sconce, seal ...) that turns flush with no frame; furniture (bookcase,
statue, pillar, hearth ...) on a slab that turns; cloth (tapestry, curtain) or a web; growth; rock. A door nobody can
block, break or pick, and a secret from one side only, is a piece of the wall too (`seamless_door()`,
`one_sided_face()`). Once found, a door from one side only that no word calls a piece of the wall is a plank door from both rooms
(`plain_from_one_side()` in `bake/edges/door_look.py`), unless its wall's kit hangs leaves of stone. A door whose name or room words say runes (`door_look.RUNED`) stays stone once found, in either kind of wall, and so does one whose rooms read its leaf as metal or stone (`hard_by_reading()`: a stone row that looks like the wall is only the disguise, and wood read from either room wins). One read as metal shows, once found, a plated leaf of iron, bronze or silver as the words say (`metal_of()`; one model, `carved.metal` in `data/door_models.json`, the metal laid on by `way_looks.gd` `METAL_TONES`), unless its kit hangs a metal leaf of its own by the door's name (`"metal": true` in `data/props/wall_kits.json`) or a room reads it as bars or a cage (`door_look.OF_BARS`), which no closed plate is. Where a way is hidden from one room only and its row hangs the leaf the other room sees, the row carries the found door of the room it is hidden from (`found_behind()` in `bake/edges/doors.py`). In a room of Men a plank door that a room calls carved and of wood (`door_look.CARVED`, `carving_of()`) hangs the carved oak leaf of `data/door_models.json` `carved` in place of plain boards. A wall kit hangs its own leaf by name (`bake/room_rules/wall_kits.py` `leaf_of()`), the lower-numbered room's name
where both rooms name it.

**Out of doors.** A door between two rooms both under the open sky, neither inside (`outdoor_edge()`), is what
`MapPresentation.door_look()` reads, the first answer winning:

1. a hand's `door_looks` on either room of the edge (`stated_look()`; `stone` means the built default);
2. a town's room (CITY or INDOORS) on either side: the door's name alone, in the town's wall;
3. the name: GROUND_DOOR_WORDS (burrow, hole, den ...) give `ground`; a growth or rock family gives that; built words
   (gate, fence, palisade ...) give `fence`, or dressed stone where a wall or a castle is named (`built_look()`);
4. the sentences of either room that speak of the way (its direction or a way-word): built words, then a fallen tree
   (`log`), then growth, then rock;
5. a wall kit either room wears: built in the kit;
6. the land: two rooms of hills or mountains are rock, anything else grows.

Both rooms read it the same way, so their copies agree. The looks: `growth` a gap in the band with `GrowthDoorway`'s
tall flanks and two halves of the growth (or cut branches, `BRANCH_DOOR`) as leaves, shaped by `growth_look()`; `rock`
a boulder between two shoulder stones that rolls aside; `ground` a low earth mound with a dark mouth;
`fence` a post-and-rail fence with a timber field gate; `log` a fallen trunk. Nothing gets a frame unless built.
A way in that stands a house model (a portal with a `model`) is drawn by that model, which hangs its leaf on its inside face only. Where
a hand states the look `fence` on the outside room's side of that way, the portal says `gated`: the way draws that gate with its own
leaf on the outside, the portal's model stands behind it, and the side pass lays the way as a course gate's (`portal_look.fence_gate()`,
`WaySides.model_of()`): the fence runs from the gate to both corners (`front_rules.beyond()` gives no front for it) and the house stands at least the course gate's gap (5.0) behind the fence line. No other look and no unstated look does this.

**Secrets.** With Discovery mode on, a secret door not found is not in `exits_of()`, so its side is a side with no way
out: no gap, leaf, frame or label, and `door_look()` is never asked. Found (`search`), the side is built again with its
leaf and "◇ name". With Discovery mode off every door is drawn as found. The label is always the map's own name
(`door_label()`); no reading or room word ever reaches a label or a command.

**A way out of an instance is named** (FEAT.325). Each way from a room of an instance to a room that is neither in that instance
nor in a place inside it (the world, an outer place or a neighbouring instance) is named by one arrow and one name
(`RoomExits.build_way_out_label()`), shown only in the player's own room. A way up or down that already has its drawn arrow
(`MapRoomView.way_arrow()`) gets the name alone, right beside that arrow; a one-way leaving by a side gets the name alone at its
floor mark; every other way gets a small arrow-and-name label at its opening. A way drawn over a wall
(`WayObject.marker()`) adds no marker of its own where this label stands. With Discovery mode on it shows only once the room
beyond has been visited, and never for a secret way not yet found. A room with no name gets no label, and where the label and
another exit word or way arrow crowd, the label stacks a line higher (as a crowded figure's name
does), and gives way only where no line above is free. It is drawn over the walls and posts in front of it, so that it reads whole. A miniature entered from the side is not an instance and has none; one entered
from above or below is drawn as a place of its own and has them. No frame or arch comes with the label
(`tests/way_out_labels_smoke.gd`).

Where the label brings its own arrow, it points where the way goes on the screen: for a side, from the room's middle through the opening as the
camera now sees it (the nearest of eight arrows, held a little past a boundary so that it does not flicker; straight ahead reads
↑), and ↑ or ↓ always for a way up or down. The name stays where it is when the arrow changes (`SteadyLabel.point_out()`). A
named window's marker (`RoomExits.way_marker()`) turns the same way.

## Buildings and their lids

**Grouping.** `MapBuildings.key_of(id)` groups roofed rooms (`encloses()`: the roofed sky, `MapLighting`) by their
exits within one frame; in the world never by touching: two interiors side by side with no way between them are two
buildings with a party wall. Inside an instance only a way between rooms standing over each other joins them; huts beside each
other, with or without a door between them, are separate buildings (the user, 2026-12-19, MAPEDIT.1471: two separate huts or
buildings are joined only where a hand states it). A hand's `one_roof` on an instance's space line makes its roofed rooms standing
beside each other one building, one roof over them (`joined()`, `SpaceNesting.one_roof()`; the Last Bridge Fortress, MAPEDIT.1427:
The Entrance Hall of the Temple under Dark Hallway's choked end). Where only some rooms of an instance are one house,
`one_roof` is a list of room groups instead, and only rooms of one group are joined (FEAT.896; never two rooms that only a hidden
way links). An instance's indoor rooms
on neighbouring cells meet, a room a hand drew narrower keeping its size while its neighbour comes to it
(`RoomPositions.meet_neighbours()`, MAPEDIT.1437); a room inside an instance is drawn at full height whatever its
rectangle (`MapLayout.scale_of()`), so one building's rooms stand one height under one lid. The building's key is its lowest room id. Every roofed group has a lid whatever its size, except a group in
rock (`under_rock()`: its ways lead only to rooms under rock), a group with a room of its own under rock (`sunk()`), a
town's streets (`streets()`, whose off-street groups are buildings of their own), a room up a tree (its canopy roofs it)
and `lidless()` rooms. Inside an instance rooms do not join through their exits, so the streets are looked for over
the exits (`on_street()`): a street room there has no lid of its own either. `building` in the overlay puts a room in or out by hand. The index is lazy: only the window's
rooms are asked.

**The lid** (`MapRoof.build()`): one ridge per building the long way, a gable where the ridge reaches the footprint's
edge, so two buildings side by side read as neighbours. From the town kit where installed (`build_kit_roof()`), else a
plain ridge with gable ends (`build_plain_roof()`); an elven roof for an elven culture (`build_elven_roof()`); a smial's
turf and its model for a hobbit hole (`build_turf()`, `build_turf_model()`). Its covering is thatch, shingles or slate
(`COVERINGS`), weighted by area (`COVERING_WEIGHTS`) and size; a small thatched or shingled house has a chimney 45% of
the time. Its base starts at `BASE` (4.15) and, once the rooms are built, lifts clear of the tallest wall, arch or door
frame under or beside it (`fit()`), up to `MAX_BASE` (6.5); its eaves overhang (`EAVE`) with a fascia over the slot. A
cell with a room directly over it gets no lid of its own. A Fornost crown that covers several rooms joins its rooms
into bodies in `BuildingIndex.join_crown_groups()`: the Garrison is two bodies, its southern wall row 3863-3866 (cell
3863 the staircase tower with its top above its storeys, no gap beside 3855) under a wall walk at the city wall's
height (9 m, `CITY_WALL_HEIGHT`, the walk's height above the ground, with its north low parapet at 9.6 m and its own
south battlements above the walk, since the city wall of `feat/fornost-walls-1223` stands outside its south face with
none, inner face on y -13.5) and its northern house under a pitched slate roof whose walls stop 8.75 m up and whose
eaves top out at 9.17 m, below the wall's north parapet, with the house's own south wall on both storeys. In every town
`WindowRoofs.walked_over()` counts only rooms of another building, so standing on the tower top takes no roof off the
row. A room under a stone crown has a stone ceiling (`HouseKitCrown.stone_crown()`). The walls have a door bay at each
way out, a plain wall while the way is hidden and not found (docs/current/house-parts.md, "A hidden way in a Fornost house"). Each body
has one lid; it opens when the player stands in one of its rooms, and the other stays, the see-through fade still fading
any lid that would hide the figure or a room behind a faded wall from the player.

**Taking it off.** `WindowRoofs.update_roofs()`: the building the character is in has no lid (`take_off()`); a smial
keeps its front. With see-through walls on, any other lid fades only where it stands between the camera and the character
(`blocks()`): inside the cone from the eye to the figure's middle, `SightCone.covers_box()`, the one test the leaves use
too (`SightCone.cone_at()`, `RADIUS` 6 units at the figure at room scale, narrowing to the eye). A lid behind
the figure or beside the cone stays (FIX.672; the near-the-character `looms()` rule, `CLOSE_REACH` 26, is gone). A wall
fades by its own plane test (`Chamber.fades()`): its plane separates the camera from the character.

## Ceilings

From the character's eyes a roofed room has a ceiling; the map's camera never sees one. `RoomCeiling.build()` chooses
the kind from the sky, the stone family and the room's words (`TIMBER_WORDS`, `STONE_WORDS`):

| Kind | Over |
|---|---|
| `rock` | a cave: uneven, faceted, humped, with hanging rock; higher in a cavern |
| `hewn` | a hall cut into rock by someone who meant it (Moria): a ribbed barrel vault of dressed blocks |
| `cut` | rock cut by hand (`masonry: hewn`): a low even arch with the pick's marks |
| `vault` | a building of stone: the vault, lower |
| `timber` | any other house: boards on beams |

Every ceiling meets its sides at one height, so open neighbours join into one roof; where the vaults of one hall step, as
over a climbing street, the higher room is closed down to the lower (`RoomCeiling.vaults_level()`); a vault runs the way its
room is open; an opening onto open sky or no room is faced; a way up is a lined shaft with a cap (`CeilingShaft`), lit at its
foot and dim at its top, never black (ADR 0624), where the way is known to lead under a roof; where rock hides the rooms from each other the cap
stands a walker's height over the top step. Large words raise it
(`LARGE_RISE`); a hand's `ceiling_rise` and the readings' ceilings layer adjust it. Meshes are shared by kind, height,
variant and sides.

## Contracts

1. Both rooms of a side read the same answer: `boundary()`, `door_look()` and the bands are functions of the edge, not
   the room (`MapPresentation`, `RoomBands`; `tests/outdoor_doors_smoke.gd`).
2. A wall is shown once, by the room with the lower key (`MapWindow.update_owners()`).
3. Natural edges wander: no band, cliff or face runs along a cell's straight edge (the bake's courses on
   their wandering centreline, `bake/side_pieces/side_pieces.py`; `tests/test_side_pieces.py`).
4. A secret door not found leaves no trace with Discovery mode on, and no label ever names a hidden door from anything
   but the map's name (`MapPresentation.boundary()`, `door_label()`; `tests/outdoor_doors_smoke.gd`, `doors_smoke`).
5. Every leaf fills the opening built for it, in every kind of wall (`RoomDoors`; `tests/doors_smoke.gd`).
6. Buildings are grouped by exits within one frame, never by touching (`MapBuildings.key_of()`;
   `tests/buildings_smoke.gd`).
7. The lid of the building the character stands in is off (`MapRoof.take_off()`).
8. The C++ tile unpacker gives GDScript's arrays, and the game runs without it (`BandBodies`;
   `tests/tile_store_smoke.gd`, `tests/native_fallback_smoke.gd`).
9. Code-built vertex-colour materials set `vertex_color_is_srgb`; kit pieces go through `Palette.shade()`.

## How to verify

| Test | Tier | What |
|---|---|---|
| `tests/doors_smoke.gd`, `tests/outdoor_doors_smoke.gd`, `tests/door_state_smoke.gd` | fast | leaves, labels, outdoor looks, swing |
| `tests/wall_kits_smoke.gd`, `tests/elven_roof_smoke.gd`, `tests/plain_roof_smoke.gd` | fast | wall kits, roofs |
| `tests/cliff_face_smoke.gd`, `tests/native_fallback_smoke.gd` | fast | the cliff look; the GDScript fallback |
| `tests/side_kinds_smoke.gd` | map | side kinds |
| `tests/buildings_smoke.gd`, `tests/ceilings_smoke.gd`, `tests/smial_roofs_smoke.gd` | map | buildings, lids, ceilings |
| `tests/town_sides_smoke.gd` | map | towns' sides |

## History

- `git show docs-archive-d6:docs/outdoor-doors.md`
- `git show docs-archive-d6:docs/guide/authoring.md` (the buildings section)
