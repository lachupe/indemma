class_name SidePieces
extends RefCounted
## The pieces the bake placed on the sides of the world (data/world/side_pieces.bin, bake/side_pieces.py, borders design 2026-11-03
## sections 7 and 9, slice P1.6; FEAT.67): the file's reader. The client draws them (SideDraw) and does not decide them.
##
## The file: "Z" + zstd (or "D" + deflate) of "SIDP", u32 header length, header JSON, records. A record is 21 bytes, little endian:
## mesh u8, role u8 (| CLOSES_BIT), x u16, y u16 (of TILE units from the tile's south-west corner), z i16 / 100, yaw u16 / 65535 turns, w u16 (the
## footprint diameter * 100), h u16 (* 100), rgb u8 x 3, edge u32 (an index into the header's `edges`). Records are sorted by tile; the
## header's `tiles` lists [tx, ty, first record, count, frame, storey] (frame_tiles). World frame: east x, north y, units (cell (X, Y)'s middle at (16 X, 16 Y)),
## the heights those of the land (GroundHeight); yaw turns from east towards north.
##
## SideDraw draws every piece of an edge it lists: a closed course, and an opening's enclosure, frame, lintel, ford and mouth (FEAT.67
## P2.2 S2). The room's own builders hang only the door's leaf there, at the entrance the header's `entrances` places (entrance_of()).
## Not drawn: an edge the edge table says is no closed course, opening or drawn way (but an open way through a kit wall the bake laid, S3.3 C); a
## palisaded ring's; a city's (its own drawer's, S3.2). A way through a kit wall on the land is the bake's walls and doorway's piece, the room's the
## leaf hung in it (kit_way(), DoorArch.hold()).

const RECORD: int = 21
## Set on a record's role byte for a piece drawn at every distance (bake/side_census.py far(): it closes its side, or its side has no exit);
## the role's index is the low 7 bits (ROLE_MASK). SideDraw never hides such a piece at a distance (FIX.505).
const CLOSES_BIT: int = 0x80
const ROLE_MASK: int = 0x7f
const TILE: float = 64.0
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")    # drawer_of(): a climb left as a slope is an opening (as MapRoomView)

var loaded: bool = false
var meshes: PackedStringArray = []
var roles: PackedStringArray = []
var edges: PackedStringArray = []
## The keys of the edges a city draws itself (the header's `city`): listed, but with no piece; the city's own rooms draw them, their final drawer (S3.2).
var city: PackedStringArray = []
## The keys of the interface beside a city (the header's `interface`, a way between frames' face in its margin too: S4c D1): listed with no piece, and counted drawn so the old builders stand down: nothing there.
var interface: PackedStringArray = []
## The keys of the edges the raised land closes (the header's `land`): no piece, and still the bake's (the old builders stand down).
var land_edges: PackedStringArray = []
## The keys another drawer shows (the header's `held`: key -> "twin" (a twin edge's pieces on the same line), "wall" (a town wall beside it),
## FEAT.67 S4 K2, or "drop" (a frame's side with no floor either side, a deathtrap's hole, FIX.418)): no piece of their own, and still the bake's
## (the old builders stand down).
var held: Dictionary = {}
## FIX.833 (Fable's calls A, D): the ways whose side another room's closed face stands on (the header's `over_wall`, {way key: the wall's key}):
## the wall stands whole, the way is drawn as its marker alone (WayObject: no opening, no leaf).
var over_wall: Dictionary = {}
## The keys of both lists, for by_city().
var city_edges: Dictionary[String, bool] = {}
## The keys of the header's `city` alone (city_draws()).
var city_own: Dictionary[String, bool] = {}
## The edge keys by index, and per edge: 1 where SideDraw draws its pieces, 0 where it leaves them out (exclude()).
var edge_index: Dictionary[String, int] = {}
var closed: PackedByteArray = PackedByteArray()
var read_closed: PackedByteArray = PackedByteArray()
var judged_on: int = -2
## Per edge: 1 where a piece of an opening's role stands on it (enclosure, join, frame, lintel, ford, mouth; not COURSE_ROLES).
var joined: PackedByteArray = PackedByteArray()
## The roles of a course's pieces (side_pieces.lay_side()); an edge with any other role's piece carries an opening's (joined).
const COURSE_ROLES: PackedStringArray = ["core", "hero", "cover", "small", "filler", "kit_wall", "kit_seam", "kit_post", "kit_plain"]
## The roles of a kit's modules (bake/side_kits.py, FEAT.67 P2.2 S3.3 B1: a cave's rock on the world's land), and per edge 1 where one stands on it
## (kit_drawn()): the room's own kit builders stand down there.
const KIT_ROLES: PackedStringArray = ["kit_wall", "kit_seam", "kit_post"]
var _shells: CaveShellFile = null
var kit_edges: PackedByteArray = PackedByteArray()
## Per edge, 1 where a plain wall of a kit's stone stands on it (role kit_plain: a plank door's, bake/side_frames.py plank_pieces(), S3.4 D1).
var plain_edges: PackedByteArray = PackedByteArray()
## Per edge, the height of the tallest piece of its wall (the pieces the bake laid are the one truth: a kit's module 4 and more, a city wall top's
## parapet and the earth wall's crest FIX.441 far lower), in units.
var top_edges: PackedFloat32Array = PackedFloat32Array()
## The header's `kits`: per kit mesh name ("kit:<pack>/<file>", ":m" its mirrored copy) {path, width, height, depth, mirror}; and the looks
## ([palette, saturation, wall look, tint], Palette.for_room()) a kit piece's rgb names (r << 8 | g; b its shade, MapRoomView.SHADES).
var kit_meshes: Dictionary = {}
var kit_looks: Array = []
## Per edge, the two rooms it borders (the key's "a:dir|b:dir"; "" for a way off the map), and the discovery answer kept per edge:
## 0 not asked, 1 drawn, 2 not (lit(); forget_lit() clears it where the discovery grew).
var room_a: PackedStringArray = []
var room_b: PackedStringArray = []
var _lit: PackedByteArray = PackedByteArray()
## Per edge key with an entrance the bake framed (the header's `entrances`): [along, width, type, mesh, look(, along_b)]: the entrance's middle in
## units from the key's first room's side middle, east along a north or south side and north along a west or east one; the gap's width;
## side_compose's entrance type; the kit's piece in a way through a kit wall ("kit:<file>", bake/side_kits.py door_mesh(), S3.3 C), "" for the
## land's frame; (FEAT.217, bins baked since; an older bin's row has four) the bake's look {frame, leaf, material, leaf_size: [w, h] or [] for the
## leaf's own size} (bake/side_frame.py header_look()); and along_b, from the second room's side middle where it differs (FIX.417: a room wider
## than a cell met on part of its side). Readers take row[0..3] by index, so either length reads.
var entrances: Dictionary = {}
## The ways a ring's gate tower stands over (the header's "tower_ways", bake/city_ring.py lay(), FIX.540): the tower's arch is the open gate,
## the room hangs no leaf there (under_tower()).
var tower_ways: Dictionary = {}
## The kit walls laid under a building model (the header's "inside_only", bake/side_frames.py inside_only(), MAPEDIT.971): edge key -> the
## building's rooms; SideKitDraw shows them only while the body stands in one of those rooms, when the model is taken off (MapRoof.take_off()).
## Read as the header gives it; a header without the key is refused (read()).
var inside_only: Dictionary = {}
## Tiles by (tx, ty): Vector2i(first record, count), the world's (frame 0, storey 0).
var tiles: Dictionary[Vector2i, Vector2i] = {}
## A local frame's tiles (bake/side_frames.py, FEAT.67 P2.2 S3.4 B), by (frame, storey, tx, ty): Vector2i(first record, count); the frame an index
## into `frames` (the header's: "" the world, then space ids), its pieces in the frame's own coordinates, z off the storey's level. A 4-column row
## (a file before B) is the world's. SideDraw draws them per frame and storey (S3.4 B2).
var frame_tiles: Dictionary[Vector4i, Vector2i] = {}
var frames: PackedStringArray = [""]
var count: int = 0
var data: PackedByteArray = PackedByteArray()
## Why it did not load, "" where it did; and how long the read took.
var reason: String = ""
var load_ms: int = 0

static func read_ahead(ways: EdgeWays) -> SidePieces:
	if ways == null:
		return null
	if ways.bake_pieces == null:
		var made := SidePieces.new()
		if not made.read():
			return null
		made.read_closed = made.closed.duplicate()
		ways.bake_pieces = made
	return ways.bake_pieces as SidePieces

static func of(ways: EdgeWays) -> SidePieces:
	var made: SidePieces = read_ahead(ways)
	if made == null:
		return null
	var catalogue: MapCatalogue = ways.catalogue_of()
	var laid: MapLayout = ways.layout_of() if ways.layout_of() != null else (catalogue.layout if catalogue != null else null)
	var version: int = laid.version if laid != null else -1
	if made.judged_on == version:
		return made
	made.closed = made.read_closed.duplicate()
	made.judged_on = version
	for key: String in made.edges:
		if pseudo(key):
			continue   # a ridge's lip crags and a way's steps are no edge of the table: they show with their rooms (rooms_of)
		var first: String = key.get_slice("|", 0)
		var edge: EdgeWay = ways.baked_record(first.get_slice(":", 0), first.get_slice(":", 1))
		if edge == null or not (edge.kind in DRAWN_KINDS or made.kit_edges[made.edge_index[key]] == 1 or made.entrances.has(key)):
			made.exclude(key)
		# A closed side of a room in a local space or an instance (place_of() "local") is the bake's where it laid pieces there or listed it
		# (closed[edge] == 1: S3.4 B, the course sides in each frame, or a city's); any other is the room's own builders'. A file made before
		# the land bake stopped laying local rooms (bake/spaces.py land_floors()) has pieces at the rooms' MMapper cells in the world: the bake
		# is re-made with it, and a city's stay.
		elif catalogue != null and not edge.kind in [EdgeWay.OPENING, EdgeWay.DRAWN] and not made.city_edges.has(key) \
				and made.closed[made.edge_index[key]] != 1 \
				and (off_land(catalogue, made.room_a[made.edge_index[key]], laid) or off_land(catalogue, made.room_b[made.edge_index[key]], laid)):
			made.exclude(key)
		# An opening of a room off the land has its doorway on the room's own side, not on the cell's edge
		# where the bake framed it. So is a closed side carrying an opening's pieces (a gate's join, its enclosure run on): drawn since S2
		# only where the frame is. A way through a kit wall in a local frame is the bake's (S3.4 C1: its walls and doorway laid in the frame).
		elif (edge.kind in [EdgeWay.OPENING, EdgeWay.DRAWN] or made.joined[made.edge_index[key]] == 1) and catalogue != null \
				and not framed_here(catalogue, key, laid) and made.kit_edges[made.edge_index[key]] != 1:
			made.exclude(key)
	return made

## Whether room `id` is drawn in a local space or an instance (place_of() "local"): not on the world's land.
static func off_land(catalogue: MapCatalogue, id: String, layout: MapLayout = null) -> bool:
	return not id.is_empty() and catalogue.rooms.has(id) and place_of(catalogue, id, layout) == "local"

## The edge table's kinds whose pieces SideDraw draws: a closed course, and an opening's or a drawn way's enclosure and frame (S2).
const DRAWN_KINDS: PackedStringArray = [EdgeWay.CLOSED, EdgeWay.VOID, EdgeWay.OPENING, EdgeWay.DRAWN]

## Whether the entrance of opening edge `key` ("a:dir|b:dir", or a face's own "a:dir|") stands where the bake framed it: every room of the key
## in one frame, the world's land or a local frame (FEAT.67 S3.4 D1: a frame's ways are framed in its own coordinates; a room drawn smaller
## than its cell has its doorway framed on its own side, in its own units: bake/side_small.py); a way between two frames (a Portal's way in) has each face in another place, framed by neither (a face keyed
## alone is: bake/side_frames.py face_key()). A kit's wall is the bake's there too (S3.3 C: its doorway, gap or mouth, kit_way()).
static func framed_here(catalogue: MapCatalogue, key: String, layout: MapLayout = null) -> bool:
	var laid: MapLayout = layout if layout != null else catalogue.layout
	var frames: Dictionary[StringName, bool] = {}
	for half: String in key.split("|"):
		var id: String = half.get_slice(":", 0)
		if id.is_empty():
			continue
		if not catalogue.rooms.has(id):
			return false
		frames[laid.frame_of(id)] = true
	return frames.size() <= 1

## Whether `key` is a ridge lip's pseudo edge, "lip:<ridge>/<room>#k" (crags on a cut face, not an edge of the table).
static func is_lip(key: String) -> bool:
	return key.begins_with("lip:")

## The pseudo sides of a walked way (bake/side_bodies.py lay_steps()): "steps:<edge key>".
const WAY_PSEUDO: PackedStringArray = ["steps:"]

## Whether `key` is a pseudo side (a lip, a ring, a room's rest, a way's steps), not an edge of the table: shown with its rooms, never excluded by
## the edge table's kind (trial 7: every "steps:" key looked up as room "steps", was excluded and none of 1,151 treads drew).
static func pseudo(key: String) -> bool:
	return is_lip(key) or is_ring(key) or is_rest(key) or way_key(key) != key

## Whether `key` is a room's own wall past the stretches its ways share, "rest:<side>/<room>#<i>" (bake/side_frames.py rests(), FIX.417:
## a room wider than a cell met by fewer rooms across than its side is long), shown with its room.
static func is_rest(key: String) -> bool:
	return key.begins_with("rest:")

## Whether `key` is a palisaded settlement's ring in a frame, "ring:<space>/<room>#<storey>" (Settlements.ring_key(), FEAT.67 S3.4 D2b): its
## run, corners and gate, shown with its room.
static func is_ring(key: String) -> bool:
	return key.begins_with("ring:")

## The edge key under a way's pseudo side `key` ("steps:9:north|7:south" gives "9:north|7:south"); `key` itself for any other.
static func way_key(key: String) -> String:
	for prefix: String in WAY_PSEUDO:
		if key.begins_with(prefix):
			return key.substr(prefix.length())
	return key

## The two rooms edge key `key` borders, [a, b] ("" for none): "a:dir|b:dir" gives both (b "" for a way off the map), a lip's
## "lip:<ridge>/<room>#k" its one room (the text after the last "/", before "#"), a ring's "ring:<space>/<room>#<storey>" and a rest's likewise; a way's "steps:" key its edge's two; any other key
## its first colon-word.
static func rooms_of(key: String) -> PackedStringArray:
	if is_lip(key) or is_ring(key) or is_rest(key):
		return PackedStringArray([key.get_slice("#", 0).get_slice("/", key.get_slice("#", 0).count("/")), ""])
	var halves: PackedStringArray = way_key(key).split("|")
	return PackedStringArray([halves[0].get_slice(":", 0), halves[1].get_slice(":", 0) if halves.size() > 1 else ""])

## Whether SideDraw draws room `id`'s side `side` of the map `catalogue` and `overlay` (drawn_side()).
static func drawn_in(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	return pieces != null and pieces.drawn_side(ways, id, side)

## Whether room `id`'s side `side` of the map `catalogue` and `overlay` is a city's own side or the interface beside one (the header's
## `city` and `interface`): the city's icon or miniature draws what closes it, so nothing of the room's own may close it (no hedge
## the words name, the user, 2026-11-05: "Bree's wall is a palisade or just bushes, drawn by the town"; a thicket stood before it).
static func by_city(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay) if catalogue != null and overlay != null else null
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	if pieces == null or side < 0 or side >= Grid.SIDES.size():
		return false
	var edge: EdgeWay = ways.baked_record(id, Grid.SIDES[side])
	return edge != null and pieces.city_edges.has(edge.key)

## The held reasons of a side the room's own builder draws (the bake decided it and laid nothing): the header's `room_drawn`, written from
## bake/side_checks.py ROOM_DRAWN, the one list (FIX.799 E4): a cliff top's side onto the sea is SeaCliffs' face (FIX.597, sea cliff 256 west).
## A file with no such list names none: every held side is another drawer's.
var room_drawn := PackedStringArray()

## The names drawer_of() answers with.
const DRAWERS: PackedStringArray = ["shell", "bake", "city", "open", "way_in", "sea_cliff", "opening", "door", "aloft", "no_record", "no_bake"]

## Which drawer draws room `id`'s side `side` of the map `catalogue` and `overlay`, asked of the deciders RoomSides.build_side() asks
## (FEAT.67 P2.2: every closed side ends up drawn by one drawer). One of DRAWERS:
##   shell      the cave shell (shell_drawn()): a way edge with a shell room, in the cave's own frame;
##   bake       SideDraw (drawn_in(): build_side()'s `baked`), a room up a tree's canopy (S3.1), an opening's or a door's side too (S2);
##   city       a city's own side or the interface beside one (by_city()), FINAL (S3.2, the user 2026-11-05): the city draws its own walls, gates
##              and entrances, its rooms' builders where its rooms stand (its space, or the land) and its icon outside; nothing on the interface;
##              only its walls, gates and entrances since S4c C5 (bake/side_city.py own_keys(): every other side of a city is the bake's);
##   sea_cliff  a cliff top's side onto the sea the bake holds for the room's SeaCliffs face (`held` reason "sea_cliff", in `room_drawn`; FIX.617
##              item 5): the face is the one drawer of that edge, from the cliff's room; the room of water across shows nothing there;
##   open       open floor (FEAT.67 S4 K0): the edge table's kind is `open` (a one-way floor, a way across open ground, a fall's edge), so
##              nothing is built and nothing should be (closure `none`); final like the city, not counted as client-drawn;
##   opening    the side has an opening (MapPresentation.boundary() `opening`, a way MUME lists and the map walls, a climb left as a slope)
##              the bake does not draw, or the bake lists it with a kind it does not draw;
##   door       MapPresentation.boundary() says a door stands in the side, and the bake does not draw it;
##   aloft      the room is up a tree (RoomFacts.canopy_of(), as MapRoomView.aloft) and the bake has no canopy for the side (found.json bake.aloft
##              missing from the bake, or no record);
##   way_in     the edge table's row is DRAWN: the way in (mouth_seats.json `drawn`, bake/mouth_choice.py) stands on the side; the room builds nothing;
##   no_record  the bake has no record for the side's edge; for a way a bake error: the game draws nothing guessed there (missing());
##   no_bake    side_pieces.bin or the baked edge table is not loaded.
## Not asked: what the view alone knows (RoomDoors.close_to_frame(), RoomSides.open_to_unclaimed(), open_to_footprint(), open_to_envelope()
## can open a side further); the smoke finds those where it counts the nodes a view really built.
static func drawer_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> String:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay) if catalogue != null and overlay != null else null
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	if pieces == null or side < 0 or side >= Grid.SIDES.size():
		return "no_bake"
	var key: String = pieces.key_of(ways, id, side)
	var listed: bool = pieces.edge_index.has(key)
	if listed and pieces.shell_edge(CaveShellFile.of(catalogue), pieces.edge_index[key], str(catalogue.layout.frame_of(id))):
		return "shell"
	if listed and pieces.city_edges.has(key):
		return "city"
	if listed and str(pieces.held.get(key, "")) in pieces.room_drawn:
		return str(pieces.held[key])
	if listed and pieces.draws(key):
		return "bake"   # a room up a tree too: its leaves and limb are the bake's canopy (S3.1), laid, or closed by the land (MAPEDIT.523)
	var edge: EdgeWay = ways.baked_record(id, Grid.SIDES[side])
	if edge != null and edge.kind == EdgeWay.OPEN:
		return "open"
	if edge != null and edge.kind == EdgeWay.DRAWN:
		return "way_in"
	if RoomFacts.canopy_of(catalogue, overlay, id) != RoomFacts.CANOPY_NONE:
		return "aloft"   # CANOPY_BAKE: found.json bake.aloft or the bake behind the map; CANOPY_FRAME: a local frame's tree room
	var way: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side)
	var opening: bool = bool(way.get("opening", false)) or MapRoomView.listed_openings.has(id + ":" + str(side))
	for other: String in catalogue.layout.beside(id, side):
		opening = opening or MapElevation.eased_between(catalogue.layout, id, other)
	if bool(way.get("door", false)):
		return "door"
	if opening:
		return "opening"
	if not listed:
		return "no_record"
	return "opening"

## Whether room `id`'s side `side` is a way the bake has no record for (drawer_of() `no_record`). The game draws nothing guessed there:
## RoomSides.build_side() reports it once and builds nothing (FEAT.67 P2.2, the user: the bake decides every side and way).
static func missing(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	if catalogue == null or overlay == null or side < 0 or side >= Grid.SIDES.size() or not catalogue.exits_of(id).has(Grid.SIDES[side]):
		return false
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	return pieces != null and not pieces.edge_index.has(pieces.key_of(ways, id, side)) and drawer_of(catalogue, overlay, id, side) == "no_record"

## Whether a city's own rooms draw room `id`'s side `side` of the map `catalogue` and `overlay` (RoomSides.build_side()'s builders: its walls,
## gates and entrances, the user 2026-11-05): read from the baked table alone, the header's `city` (bake/side_city.py own_keys()), never from
## the rooms' terrain. Every other side is the bake's, or nothing stands there (FEAT.67: the bake DECIDES a side once). False with no bake.
static func city_draws(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay) if catalogue != null and overlay != null else null
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	if pieces == null or side < 0 or side >= Grid.SIDES.size():
		return false
	var key: String = pieces.key_of(ways, id, side)
	# A gate a ring's tower governs (tower_ways) is the ring's gap, never the city's own wall across it (FIX.540's shots: Tharbad's south gate
	# shut by the old builders' pale wall).
	return not key.is_empty() and pieces.city_own.has(key) and not pieces.tower_ways.has(key)

## Where room `id` is drawn: "land" (the world's frame at its cell's full size), "small" (the world's frame, smaller than its cell) or
## "local" (in a local space or an instance: not on the world's land).
static func place_of(catalogue: MapCatalogue, id: String, on_layout: MapLayout = null) -> String:
	var layout: MapLayout = on_layout if on_layout != null else catalogue.layout
	if layout.frame_of(id) != MapLayout.WORLD:
		return "local"
	return "small" if layout.scale_of(id) < 1.0 - MapLayout.RECT_EPSILON else "land"

## The key of the pieces of room `id`'s side `side`: the face's own key ("id:dir|", bake/side_frames.py face_key()) where the bake keyed that face
## alone (a way whose other face stands in another frame: a plank door's wall in a house entered from the world, FEAT.67 S3.4 D1), else its edge's
## key; "" for no edge.
func key_of(ways: EdgeWays, id: String, side: int) -> String:
	if side < 0 or side >= Grid.SIDES.size():
		return ""
	var own: String = "%s:%s|" % [id, Grid.SIDES[side]]
	if edge_index.has(own):
		return own
	var edge: EdgeWay = ways.baked_record(id, Grid.SIDES[side])
	return edge.key if edge != null else ""

## The bake's cave shells (FEAT.212 POC), handed over by SideDraw.
func use_shells(file: CaveShellFile) -> void:
	_shells = file

func shells() -> CaveShellFile:
	return _shells if _shells != null else CaveShellFile.new()

## Whether record `at` is a kit's wall on a side only rooms of a cave shell share: the shell stands there instead.
func shell_wall(at: int) -> bool:
	if not roles[data[at * RECORD + 1] & ROLE_MASK] in KIT_ROLES or _shells == null or _shells.owned.is_empty():
		return false
	var edge: int = data.decode_u32(at * RECORD + 17)
	return (room_a[edge].is_empty() or _shells.owns(room_a[edge])) and (room_b[edge].is_empty() or _shells.owns(room_b[edge]))

## Whether edge `edge` is a way between two rooms of a cave shell: the shell's rock is its opening and no frame stands there, at a door too
## (the user, 2026-11-23: "no need to place an extra archway object"; "even for the door"). The door's leaf hangs in the rock.
## On a way out of the cave into another place, the same in the cave's own frame (`frame`, an index into `frames`); the other place keeps its side.
func shell_gap(edge: int, frame: int = -1) -> bool:
	return shell_edge(_shells, edge, frames[frame] if frame >= 0 and frame < frames.size() else "")

func shell_edge(shells: CaveShellFile, edge: int, frame: String) -> bool:
	if shells == null or shells.owned.is_empty():
		return false
	if not room_a[edge].is_empty() and not room_b[edge].is_empty() and shells.owns(room_a[edge]) and shells.owns(room_b[edge]):
		return true
	if frame.is_empty():
		return false
	var own: String = edges[edge].get_slice(":", 0)
	return frame in [str(shells.frame_of.get(room_a[edge], "")), str(shells.frame_of.get(room_b[edge], "")), str(shells.frame_of.get(own, ""))]

static func shell_drawn(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay) if catalogue != null and overlay != null else null
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	if pieces == null or side < 0 or side >= Grid.SIDES.size():
		return false
	var key: String = pieces.key_of(ways, id, side)
	return pieces.edge_index.has(key) and pieces.shell_edge(CaveShellFile.of(catalogue), pieces.edge_index[key], str(catalogue.layout.frame_of(id)))

## Whether SideDraw draws room `id`'s side `side` (its course, or an opening's enclosure and frame).
func drawn_side(ways: EdgeWays, id: String, side: int) -> bool:
	var key: String = key_of(ways, id, side)
	return not key.is_empty() and draws(key)

## Whether SideDraw draws room `id`'s side `side` with a kit's modules (KIT_ROLES): its walls are the bake's, the room builds none of them (S3.3 B1).
func kit_drawn(ways: EdgeWays, id: String, side: int) -> bool:
	var key: String = key_of(ways, id, side)
	return not key.is_empty() and draws(key) and kit_edges[edge_index[key]] == 1

## Whether SideDraw draws a wall on room `id`'s side `side`: a kit's modules (kit_drawn()) or a plain wall of a kit's stone (`plain_edges`), not a
## course (a hedge, a low field wall). What hangs on a wall asks it (RoomSides.walled()), so a torch or a mural is not hung over a course.
func wall_drawn(ways: EdgeWays, id: String, side: int) -> bool:
	var key: String = key_of(ways, id, side)
	return not key.is_empty() and draws(key) and (kit_edges[edge_index[key]] == 1 or plain_edges[edge_index[key]] == 1)

## How high the wall SideDraw draws on room `id`'s side `side` stands over the floor (wall_drawn()): the tallest of the pieces the bake laid on the
## edge (a plank door's plain wall, a kit's modules, a wall top's low parapet); 0.0 where it draws no wall. What the room's lid and ceiling meet there
## (RoomSides.side_top(), S3.4 D1): the room's own group holds only a door's leaf, and a ceiling carried down to the leaf's top stood as a dark band
## over the wall.
func wall_top(ways: EdgeWays, id: String, side: int) -> float:
	if not wall_drawn(ways, id, side):
		return 0.0
	return top_edges[edge_index[key_of(ways, id, side)]]

## The piece in the way through room `id`'s side `side` where the bake walls the side with a kit (S3.3 C): its `entrances` row's mesh without
## "kit:" ("wallkits/dwarven/gate", "cavekit/gate-rock", "look/timber/gate"), "-" for a bare gap or a secret's whole wall, "" where the bake
## lays no kit wall on the side (DoorArch.hold()).
func kit_way(ways: EdgeWays, id: String, side: int) -> String:
	var key: String = key_of(ways, id, side)
	if key.is_empty() or not draws(key) or kit_edges[edge_index[key]] == 0:
		return ""
	var row: Array = entrances.get(key, [])
	var name: String = str(row[3]) if row.size() > 3 else ""
	return name.trim_prefix("kit:") if not name.is_empty() else "-"

## Reads `path` (the bake folder's side_pieces.bin where none is given: BakeFolder.named(), so MUME_WORLD_FINE reaches a scratch bake's).
## False (with `reason`) where the file is missing or not this format.
func read(path: String = "") -> bool:
	var began: int = Time.get_ticks_msec()
	if path.is_empty():
		path = BakeFolder.named("side_pieces.bin")
	loaded = false
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if packed.size() < 9:
		reason = "cannot read " + path
		return false
	var raw: PackedByteArray
	match char(packed[0]):
		"Z":
			var frame: PackedByteArray = packed.slice(1)
			var size: int = zstd_size(frame)
			if size <= 0:
				reason = path + ": the zstd frame does not say its size"
				return false
			raw = frame.decompress(size, FileAccess.COMPRESSION_ZSTD)
		"D": raw = packed.slice(1).decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE)
		_:
			reason = path + ": unknown codec " + char(packed[0])
			return false
	return from_raw(raw, began)

## The content size a zstd frame's header states (0 where it states none).
static func zstd_size(frame: PackedByteArray) -> int:
	if frame.size() < 6 or frame.decode_u32(0) != 0xFD2FB528:
		return 0
	var descriptor: int = frame[4]
	var flag: int = descriptor >> 6
	var single: bool = ((descriptor >> 5) & 1) == 1
	var at: int = 5 + (0 if single else 1) + [0, 1, 2, 4][descriptor & 3]
	match flag:
		0: return int(frame[at]) if single else 0
		1: return frame.decode_u16(at) + 256
		2: return frame.decode_u32(at)
	return int(frame.decode_u64(at))

## Takes the decompressed bytes (a test's own file as well).
func from_raw(raw: PackedByteArray, began: int = -1) -> bool:
	if began < 0:
		began = Time.get_ticks_msec()
	if raw.size() < 8 or raw.slice(0, 4).get_string_from_ascii() != "SIDP":
		reason = "not a side pieces file"
		return false
	var head_size: int = raw.decode_u32(4)
	var head: Variant = JSON.parse_string(raw.slice(8, 8 + head_size).get_string_from_utf8())
	if not head is Dictionary or int((head as Dictionary).get("schema", 0)) != 1:
		reason = "unknown header or schema"
		return false
	var header: Dictionary = head
	if not header.get("inside_only") is Dictionary:
		reason = "the header has no `inside_only` table (MAPEDIT.971 added it): rebake it"
		push_error("SidePieces: " + reason)
		return false
	meshes = PackedStringArray(header.get("meshes", []))
	roles = PackedStringArray(header.get("roles", []))
	edges = PackedStringArray(header.get("edges", []))
	count = int(header.get("count", 0))
	data = raw.slice(8 + head_size)
	if data.size() != count * RECORD:
		reason = "records are %d bytes, the header says %d pieces" % [data.size(), count]
		return false
	edge_index.clear()
	room_a.resize(edges.size())
	room_b.resize(edges.size())
	_lit.resize(edges.size())
	_lit.fill(0)
	for i: int in range(edges.size()):
		edge_index[edges[i]] = i
		var rooms: PackedStringArray = rooms_of(edges[i])
		room_a[i] = rooms[0]
		room_b[i] = rooms[1]
	entrances = header.get("entrances", {}) as Dictionary if header.get("entrances", {}) is Dictionary else {}
	tower_ways.clear()
	for key: Variant in header.get("tower_ways", []):
		tower_ways[str(key)] = true
	city = PackedStringArray(header.get("city", []))
	interface = PackedStringArray(header.get("interface", []))
	city_edges.clear()
	city_own.clear()
	for key: String in city + interface:
		city_edges[key] = true
	for key: String in city:
		city_own[key] = true
	tiles.clear()
	frame_tiles.clear()
	frames = PackedStringArray(header.get("frames", [""]))
	for entry: Variant in header.get("tiles", []):
		var row: Array = entry
		if row.size() > 5 and (int(row[4]) != 0 or int(row[5]) != 0):
			frame_tiles[Vector4i(int(row[4]), int(row[5]), int(row[0]), int(row[1]))] = Vector2i(int(row[2]), int(row[3]))
			continue
		tiles[Vector2i(int(row[0]), int(row[1]))] = Vector2i(int(row[2]), int(row[3]))
	land_edges = PackedStringArray(header.get("land", []))
	var kits: Dictionary = header.get("kits", {}) as Dictionary if header.get("kits", {}) is Dictionary else {}
	kit_meshes = kits.get("meshes", {}) as Dictionary if kits.get("meshes", {}) is Dictionary else {}
	for name: String in kit_meshes:   # a wall look's parapet box in a file baked before FIX.554 named a .glb of the look (none): its look and piece by its name
		var row: Dictionary = kit_meshes[name]
		if bool(row.get("box", false)) and not row.has("look") and name.begins_with("kit:look/") and name.get_slice_count("/") == 3:
			row["look"] = name.get_slice("/", 1)
			row["piece"] = name.get_slice("/", 2).trim_suffix(":box")
			row["path"] = ""
	kit_looks = kits.get("looks", []) as Array if kits.get("looks", []) is Array else []
	held = header.get("held", {}) as Dictionary if header.get("held", {}) is Dictionary else {}
	inside_only = header.get("inside_only", {}) as Dictionary if header.get("inside_only", {}) is Dictionary else {}
	over_wall = header.get("over_wall", {}) as Dictionary if header.get("over_wall", {}) is Dictionary else {}
	room_drawn = PackedStringArray()
	for reason: Variant in (header.get("room_drawn", []) as Array if header.get("room_drawn", []) is Array else []):
		room_drawn.append(str(reason))
	var shown_elsewhere := PackedStringArray()
	for key: Variant in held:
		if not str(held[key]) in room_drawn:
			shown_elsewhere.append(str(key))
	_mark_closed(land_edges + interface + shown_elsewhere)   # held: another drawer shows it (a twin's pieces on its line, a town wall); not the room's own (`room_drawn`)
	for key: String in city:
		exclude(key)   # a city's walls, gates and entrances are its own rooms' (S3.2: the city is their one drawer; the bake lays nothing there)
	loaded = true
	reason = ""
	load_ms = Time.get_ticks_msec() - began
	return true

## closed[edge]: 1 where a piece stands on the edge, whatever its role (a course, an opening's enclosure and frame: FEAT.67 P2.2 S2). An
## edge with no piece is drawn by the bake only where nothing is meant to stand: the raised land closes it (the header's `land`), it is a
## city's interface, or another drawer shows it (`held`: a twin edge's pieces on the same line, a town wall beside it; FEAT.67 S4 K2); any
## other empty edge keeps its old builders, else nothing drew it (MAPEDIT.523: 214 edges on 557b53e1a,
## Dead End 120445's three sides among them, their pieces dropped on water the client does not draw).
func _mark_closed(empty: PackedStringArray) -> void:
	closed.resize(edges.size())
	closed.fill(0)
	joined.resize(edges.size())
	joined.fill(0)
	kit_edges.resize(edges.size())
	kit_edges.fill(0)
	plain_edges.resize(edges.size())
	plain_edges.fill(0)
	top_edges.resize(edges.size())
	top_edges.fill(0.0)
	for at: int in range(count):
		var edge: int = data.decode_u32(at * RECORD + 17)
		closed[edge] = 1
		var role: String = roles[data[at * RECORD + 1] & ROLE_MASK]
		if not role in COURSE_ROLES:
			joined[edge] = 1
		if role in KIT_ROLES:
			kit_edges[edge] = 1
		elif role == "kit_plain":
			plain_edges[edge] = 1
		if role in KIT_ROLES or role == "kit_plain":
			top_edges[edge] = maxf(top_edges[edge], data.decode_u16(at * RECORD + 12) / 100.0)
	for key: String in empty:
		if edge_index.has(key):
			closed[edge_index[key]] = 1

## Whether edge number `edge` shows under `map`'s Discovery rule: one of the rooms it borders is drawn (MapCatalogue.drawn(), as every
## room's own sides, bands and props); always where `map` is null. Kept per edge until forget_lit().
func lit(edge: int, map: MapCatalogue) -> bool:
	if map == null:
		return true
	var known: int = _lit[edge]
	if known == 0:
		known = 1 if map.drawn(room_a[edge]) or map.drawn(room_b[edge]) else 2
		_lit[edge] = known
	return known == 1

## Whether edge number `edge` is drawn with the body in room `body`: one of its rooms is drawn with it (Storeys.drawn_with(), the window's
## own rule for its room views). A miniature's storeys the window leaves out -- the floors over the one the body stands on, a cellar under
## the entrance's -- leave their walls out with their rooms: the North Tower's and the Battlements' walls (18806, 18807, the rooms over the
## Mustering Grounds in a-space-in-rohan-1) stood in the air beside the Commander's Tent, their floors not drawn. Always where `map` is null
## or `body` empty.
func drawn_with(edge: int, map: MapCatalogue, body: String) -> bool:
	if map == null or body.is_empty() or map.layout.lifted.subs.is_empty():
		return true
	return Storeys.drawn_with(map.layout, room_a[edge], body) \
		or (not room_b[edge].is_empty() and Storeys.drawn_with(map.layout, room_b[edge], body))

## Drops the kept discovery answers (the map's discovery changed).
func forget_lit() -> void:
	_lit.fill(0)

## Takes edge `key` out of what is drawn (the edge table says it is no closed course).
func exclude(key: String) -> void:
	var at: int = edge_index.get(key, -1)
	if at >= 0:
		closed[at] = 0

## Whether SideDraw draws edge `key` (it is listed and not excluded).
func draws(key: String) -> bool:
	var at: int = edge_index.get(key, -1)
	return loaded and at >= 0 and closed[at] == 1

## The piece at record `at`, as the draw reads it: world x and y (units), z, yaw (radians from east towards north), the footprint
## diameter and height (units), the colour, the mesh and role names, whether it closes its side (CLOSES_BIT), the edge key.
func piece(tile: Vector2i, at: int) -> Dictionary:
	var offset: int = at * RECORD
	return {
		"mesh": meshes[data[offset]], "role": roles[data[offset + 1] & ROLE_MASK], "closes": data[offset + 1] & CLOSES_BIT != 0,
		"x": tile.x * TILE + data.decode_u16(offset + 2) / 65535.0 * TILE,
		"y": tile.y * TILE + data.decode_u16(offset + 4) / 65535.0 * TILE,
		"z": data.decode_s16(offset + 6) / 100.0, "yaw": data.decode_u16(offset + 8) / 65535.0 * TAU,
		"w": data.decode_u16(offset + 10) / 100.0, "h": data.decode_u16(offset + 12) / 100.0,
		"colour": Color8(data[offset + 14], data[offset + 15], data[offset + 16]), "edge": edges[data.decode_u32(offset + 17)]}

## Where the bake framed the entrance of room `id`'s side `side`, in the room's own frame: Vector2(along, width), `along` the gap's middle
## from the side's middle (+x along a north or south side, +z along a west or east one, as RoomDoors.door_slot()), `width` the gap's.
## Vector2(NAN, NAN) where SideDraw does not draw the side or the bake framed no entrance there (a secret); Vector2(NAN, 0) under a way-in
## model (the header's type "model", found.json's portals: the model holds its own leaf, the room hangs none).
func entrance_of(ways: EdgeWays, id: String, side: int) -> Vector2:
	var key: String = key_of(ways, id, side)
	if key.is_empty() or not draws(key) or not entrances.has(key):
		return Vector2(NAN, NAN)
	var row: Array = entrances[key]
	if str(row[2]) == "model":
		return Vector2(NAN, 0.0)
	# The row's `along` is from the key's first room's side middle; a sixth column is the second room's, where a room wider than a cell
	# shares only part of its side (bake/side_bodies.py entrances_of(), FIX.417).
	var along: float = float(row[5]) if row.size() > 5 and room_b[edge_index[key]] == id else float(row[0])
	# The plan's `along` runs north along a west or east side, the room's +z south.
	return Vector2(along * (-1.0 if side % 2 == 0 else 1.0), float(row[1]))

## Whether a ring's gate tower stands over room `id`'s way through side `side` (tower_ways): no leaf hangs there.
func under_tower(ways: EdgeWays, id: String, side: int) -> bool:
	var key: String = key_of(ways, id, side)
	return not key.is_empty() and tower_ways.has(key)

## The bake's fitted look of the entrance on room `id`'s side `side` (the row's 5th element: frame, leaf, material, leaf_size [w, h] or []
## for the leaf's own size; FEAT.217), {} where the side has no entrance or the row is an older bin's of four.
func look_of(ways: EdgeWays, id: String, side: int) -> Dictionary:
	var key: String = key_of(ways, id, side)
	if key.is_empty():
		return {}
	if not draws(key) or not entrances.has(key):
		return {}
	var row: Array = entrances[key]
	return row[4] if row.size() > 4 and row[4] is Dictionary else {}
