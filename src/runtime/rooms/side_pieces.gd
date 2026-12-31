class_name SidePieces
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

const FILE: String = BakeFolder.SIDE_PIECES
const RECORD: int = 23
const SCHEMA: int = 4
const MESH_AT: int = 21
const CLOSES_BIT: int = 0x80
const ROLE_MASK: int = 0x7f
const TILE: float = 64.0
const INWARD: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)]
const LENT: String = "stretch"
const POST: String = "kit_post"
const STANDING_HEIGHT: float = 0.35
const STANDING_RADIUS: float = 0.2
const STANDING_WIDEST: float = 1.5
const STANDING_VERTICAL: float = 2.5

var loaded: bool = false
var meshes: PackedStringArray = []
var roles: PackedStringArray = []
var edges: PackedStringArray = []
var interface: PackedStringArray = []
var land_edges: PackedStringArray = []
var held: Dictionary = {}
var over_wall: Dictionary = {}
var interface_edges: Dictionary[String, bool] = {}
var edge_index: Dictionary[String, int] = {}
var closed: PackedByteArray = PackedByteArray()
var joined: PackedByteArray = PackedByteArray()
const CLOSED: int = 1
const JOINED: int = 2
const KIT: int = 4
const PLAIN: int = 8
var _shells: TileStore = null
const TAKEN_SHELL: int = 1
const TAKEN_ROCK_WALL: int = 2
var _taken: PackedByteArray = PackedByteArray()
var kit_edges: PackedByteArray = PackedByteArray()
var plain_edges: PackedByteArray = PackedByteArray()
var _role_flags: PackedByteArray = PackedByteArray()
var _walls: PackedInt32Array = PackedInt32Array()
var _layouts: Array = []
var _shapes: Array = []
var rests: Dictionary = {}
const STANDS_FROM: float = 0.1
var kit_meshes: Dictionary = {}
var kit_looks: Array = []
var room_a: PackedStringArray = []
var room_b: PackedStringArray = []
var _lit: PackedByteArray = PackedByteArray()
var _houses: Dictionary = {}
var _houses_read: bool = false
var _away: Dictionary[String, bool] = {}
var entrances: Dictionary = {}
var ring_houses: Dictionary = {}
var ring_faces: Dictionary = {}
var ring_rows: Dictionary = {}
var arches: Dictionary = {}
var inside_only: Dictionary = {}
var concealed_frames: Dictionary = {}
var frame_ways: Dictionary = {}
var together: Dictionary[String, PackedStringArray] = {}
var tiles: Dictionary[Vector2i, Vector2i] = {}
var frame_tiles: Dictionary[Vector4i, Vector2i] = {}
var _room_tiles: Dictionary[String, Dictionary] = {}
var _posts: Dictionary[Vector4i, PackedInt32Array] = {}
var frames: PackedStringArray = [""]
var count: int = 0
var data: PackedByteArray = PackedByteArray()
var reason: String = ""
var load_ms: int = 0
var refused_file: Array = []

static func _stamp_of(path: String) -> Array:
	LapSpy.lap("side_pieces:76")
	var file := FileAccess.open(path, FileAccess.READ)
	LapSpy.lap("side_pieces:77")
	if file == null:
		LapSpy.lap("side_pieces:78")
		return [path]
	LapSpy.lap("side_pieces:79")
	return [path, FileAccess.get_modified_time(path), file.get_length()]

static func of(ways: BakedEdges, on_layout: MapLayout = null) -> SidePieces:
	LapSpy.lap("side_pieces:82")
	if ways == null:
		LapSpy.lap("side_pieces:83")
		return null
	LapSpy.lap("side_pieces:84")
	var kept := ways.bake_pieces as SidePieces
	LapSpy.lap("side_pieces:85")
	if kept != null and kept.refused_file.is_empty():
		LapSpy.lap("side_pieces:86")
		return kept
	LapSpy.lap("side_pieces:87")
	var path: String = MapBake.in_map(ways.catalogue_of(), FILE)
	LapSpy.lap("side_pieces:88")
	var stamp: Array = _stamp_of(path)
	LapSpy.lap("side_pieces:89")
	if kept != null and kept.refused_file == stamp:
		LapSpy.lap("side_pieces:90")
		return null
	LapSpy.lap("side_pieces:91")
	var made := SidePieces.new()
	LapSpy.lap("side_pieces:92")
	if not made.read(path):
		LapSpy.lap("side_pieces:93")
		made.refused_file = stamp
		LapSpy.lap("side_pieces:94")
		ways.bake_pieces = made
		LapSpy.lap("side_pieces:95")
		if stamp.size() > 1:
			LapSpy.lap("side_pieces:96")
			push_error("SidePieces: " + made.reason)
		LapSpy.lap("side_pieces:97")
		return null
	LapSpy.lap("side_pieces:98")
	var catalogue: MapCatalogue = ways.catalogue_of()
	LapSpy.lap("side_pieces:99")
	var laid: MapLayout = on_layout if on_layout != null else (catalogue.layout if catalogue != null else null)
	LapSpy.lap("side_pieces:100")
	for key: String in made.edges:
		LapSpy.lap("side_pieces:101")
		if pseudo(key):
			LapSpy.lap("side_pieces:102")
			continue
		LapSpy.lap("side_pieces:103")
		var first: String = key.get_slice("|", 0)
		LapSpy.lap("side_pieces:104")
		var kind: String = ways.kind_of(first.get_slice(":", 0), first.get_slice(":", 1))
		LapSpy.lap("side_pieces:105")
		if kind.is_empty() or not (kind in DRAWN_KINDS or made.kit_edges[made.edge_index[key]] == 1 or made.entrances.has(key)):
			LapSpy.lap("side_pieces:106")
			made.exclude(key)
		elif catalogue != null and not kind in [EdgeWay.OPENING, EdgeWay.DRAWN] and not made.interface_edges.has(key) \
				and made.closed[made.edge_index[key]] != 1 \
				and (off_land(catalogue, made.room_a[made.edge_index[key]], laid) or off_land(catalogue, made.room_b[made.edge_index[key]], laid)):
			LapSpy.lap("side_pieces:110")
			made.exclude(key)
		elif (kind in [EdgeWay.OPENING, EdgeWay.DRAWN] or made.joined[made.edge_index[key]] == 1) and catalogue != null \
				and not framed_here(catalogue, key, laid) and made.kit_edges[made.edge_index[key]] != 1:
			LapSpy.lap("side_pieces:113")
			made.exclude(key)
	LapSpy.lap("side_pieces:114")
	ways.bake_pieces = made
	LapSpy.lap("side_pieces:115")
	return made

static func off_land(catalogue: MapCatalogue, id: String, layout: MapLayout = null) -> bool:
	LapSpy.lap("side_pieces:118")
	return not id.is_empty() and catalogue.room_table.has(id) and place_of(catalogue, id, layout) == "local"

const DRAWN_KINDS: PackedStringArray = [EdgeWay.CLOSED, EdgeWay.VOID, EdgeWay.OPENING, EdgeWay.DRAWN]

static func framed_here(catalogue: MapCatalogue, key: String, layout: MapLayout = null) -> bool:
	LapSpy.lap("side_pieces:123")
	var laid: MapLayout = layout if layout != null else catalogue.layout
	LapSpy.lap("side_pieces:124")
	var frames: Dictionary[StringName, bool] = {}
	LapSpy.lap("side_pieces:125")
	for half: String in key.split("|"):
		LapSpy.lap("side_pieces:126")
		var id: String = half.get_slice(":", 0)
		LapSpy.lap("side_pieces:127")
		if id.is_empty():
			LapSpy.lap("side_pieces:128")
			continue
		LapSpy.lap("side_pieces:129")
		if not catalogue.room_table.has(id):
			LapSpy.lap("side_pieces:130")
			return false
		LapSpy.lap("side_pieces:131")
		frames[laid.frame_of(id)] = true
	LapSpy.lap("side_pieces:132")
	return frames.size() <= 1

static func is_lip(key: String) -> bool:
	LapSpy.lap("side_pieces:135")
	return key.begins_with("lip:")

const WAY_PSEUDO: PackedStringArray = ["steps:"]
const REST: String = "rest:"

static func pseudo(key: String) -> bool:
	LapSpy.lap("side_pieces:141")
	return is_lip(key) or is_ring(key) or is_rest(key) or way_key(key) != key

static func is_rest(key: String) -> bool:
	LapSpy.lap("side_pieces:144")
	return key.begins_with(REST)

static func is_lone_rest(key: String) -> bool:
	LapSpy.lap("side_pieces:147")
	return is_rest(key) and not key.contains("|")

static func is_ring(key: String) -> bool:
	LapSpy.lap("side_pieces:150")
	return key.begins_with("ring:")

static func way_key(key: String) -> String:
	LapSpy.lap("side_pieces:153")
	for prefix: String in WAY_PSEUDO:
		LapSpy.lap("side_pieces:154")
		if key.begins_with(prefix):
			LapSpy.lap("side_pieces:155")
			return key.substr(prefix.length())
	LapSpy.lap("side_pieces:156")
	return key

static func sides_of(key: String) -> Array[Array]:
	LapSpy.lap("side_pieces:159")
	var found: Array[Array] = []
	LapSpy.lap("side_pieces:160")
	if is_lone_rest(key):
		LapSpy.lap("side_pieces:161")
		found.append([rooms_of(key)[0], Grid.SIDES.find(key.get_slice("/", 0).trim_prefix(REST))])
		LapSpy.lap("side_pieces:162")
		return found
	LapSpy.lap("side_pieces:163")
	for face: String in key.trim_prefix(REST).split("|", false):
		LapSpy.lap("side_pieces:164")
		found.append([face.get_slice(":", 0), Grid.SIDES.find(face.get_slice(":", 1))])
	LapSpy.lap("side_pieces:165")
	return found

static func rooms_of(key: String) -> PackedStringArray:
	LapSpy.lap("side_pieces:168")
	if is_lip(key) or is_ring(key) or is_lone_rest(key):
		LapSpy.lap("side_pieces:169")
		return PackedStringArray([key.get_slice("#", 0).get_slice("/", key.get_slice("#", 0).count("/")), ""])
	LapSpy.lap("side_pieces:170")
	var halves: PackedStringArray = way_key(key).trim_prefix(REST).split("|")
	LapSpy.lap("side_pieces:171")
	return PackedStringArray([halves[0].get_slice(":", 0), halves[1].get_slice(":", 0) if halves.size() > 1 else ""])

static func drawn_in(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy.lap("side_pieces:174")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy.lap("side_pieces:175")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy.lap("side_pieces:176")
	return pieces != null and pieces.drawn_side(ways, id, side)

static func closed_arrival(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy.lap("side_pieces:179")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy.lap("side_pieces:180")
	var edge: EdgeWay = ways.record_at(id, side) if ways != null and ways.loaded() else null
	LapSpy.lap("side_pieces:181")
	if edge == null or not edge.one_way or not edge.far_of(id).is_empty():
		LapSpy.lap("side_pieces:182")
		return false
	LapSpy.lap("side_pieces:183")
	var pieces: SidePieces = SidePieces.of(ways)
	LapSpy.lap("side_pieces:184")
	var key: String = "%s:%s|" % [id, Grid.SIDES[side]]
	LapSpy.lap("side_pieces:185")
	return pieces != null and not pieces.entrances.has(key) and not pieces.wall_layout(key).is_empty()

static func in_interface(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy.lap("side_pieces:188")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy.lap("side_pieces:189")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy.lap("side_pieces:190")
	if pieces == null or side < 0 or side >= Grid.SIDES.size():
		LapSpy.lap("side_pieces:191")
		return false
	LapSpy.lap("side_pieces:192")
	var edge: EdgeWay = ways.record(id, Grid.SIDES[side])
	LapSpy.lap("side_pieces:193")
	return edge != null and pieces.interface_edges.has(edge.key)

var room_drawn := PackedStringArray()

const DRAWERS: PackedStringArray = ["shell", "bake", "interface", "open", "way_in", "sea_cliff", "opening", "door", "aloft", "no_record", "no_bake"]

static func drawer_of(catalogue: MapCatalogue, id: String, side: int) -> String:
	LapSpy.lap("side_pieces:200")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy.lap("side_pieces:201")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy.lap("side_pieces:202")
	if pieces == null or side < 0 or side >= Grid.SIDES.size():
		LapSpy.lap("side_pieces:203")
		return "no_bake"
	LapSpy.lap("side_pieces:204")
	var key: String = pieces.key_of(ways, id, side)
	LapSpy.lap("side_pieces:205")
	var listed: bool = pieces.edge_index.has(key)
	LapSpy.lap("side_pieces:206")
	if listed and pieces.shell_edge(TileStore.of(catalogue), pieces.edge_index[key], str(catalogue.layout.frame_of(id))):
		LapSpy.lap("side_pieces:207")
		return "shell"
	LapSpy.lap("side_pieces:208")
	if listed and pieces.interface_edges.has(key):
		LapSpy.lap("side_pieces:209")
		return "interface"
	LapSpy.lap("side_pieces:210")
	if listed and str(pieces.held.get(key, "")) in pieces.room_drawn:
		LapSpy.lap("side_pieces:211")
		return str(pieces.held[key])
	LapSpy.lap("side_pieces:212")
	if listed and pieces.draws(key):
		LapSpy.lap("side_pieces:213")
		return "bake"
	LapSpy.lap("side_pieces:214")
	var edge: EdgeWay = ways.record(id, Grid.SIDES[side])
	LapSpy.lap("side_pieces:215")
	if edge != null and edge.kind == EdgeWay.OPEN:
		LapSpy.lap("side_pieces:216")
		return "open"
	LapSpy.lap("side_pieces:217")
	if edge != null and edge.kind == EdgeWay.DRAWN:
		LapSpy.lap("side_pieces:218")
		return "way_in"
	LapSpy.lap("side_pieces:219")
	if BakedRooms.flag(catalogue, id, "aloft"):
		LapSpy.lap("side_pieces:220")
		return "aloft"
	LapSpy.lap("side_pieces:221")
	var way: Dictionary = KnownExits.closure_on(catalogue, id, side)
	LapSpy.lap("side_pieces:222")
	var opening: bool = bool(way.get("opening", false)) or MapRoomView.listed_openings.has(id + ":" + str(side))
	LapSpy.lap("side_pieces:223")
	for other: String in catalogue.layout.beside(id, side):
		LapSpy.lap("side_pieces:224")
		opening = opening or ElevationRead.eased_between(catalogue.layout, id, other)
	LapSpy.lap("side_pieces:225")
	if bool(way.get("door", false)):
		LapSpy.lap("side_pieces:226")
		return "door"
	LapSpy.lap("side_pieces:227")
	if opening:
		LapSpy.lap("side_pieces:228")
		return "opening"
	LapSpy.lap("side_pieces:229")
	if not listed:
		LapSpy.lap("side_pieces:230")
		return "no_record"
	LapSpy.lap("side_pieces:231")
	return "opening"

static func missing(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	LapSpy.lap("side_pieces:234")
	if catalogue == null or overlay == null or side < 0 or side >= Grid.SIDES.size() or not catalogue.exits_of(id).has(Grid.SIDES[side]):
		LapSpy.lap("side_pieces:235")
		return false
	LapSpy.lap("side_pieces:236")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy.lap("side_pieces:237")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy.lap("side_pieces:238")
	return pieces != null and not pieces.edge_index.has(pieces.key_of(ways, id, side)) and drawer_of(catalogue, id, side) == "no_record"

func covered_rooms(catalogue: MapCatalogue, edge: String) -> PackedStringArray:
	LapSpy.lap("side_pieces:241")
	if not inside_only.has(edge):
		LapSpy.lap("side_pieces:242")
		return PackedStringArray()
	LapSpy.lap("side_pieces:243")
	var listed: Array = inside_only[edge]
	LapSpy.lap("side_pieces:244")
	var fronts := BuildingIndex.resolved(catalogue, "fronts")
	LapSpy.lap("side_pieces:245")
	var rooms := PackedStringArray()
	LapSpy.lap("side_pieces:246")
	for face: Array in sides_of(edge):
		LapSpy.lap("side_pieces:247")
		var id := str(face[0])
		LapSpy.lap("side_pieces:248")
		rooms.append(id)
		LapSpy.lap("side_pieces:249")
		if id in listed and fronts.has(id):
			LapSpy.lap("side_pieces:250")
			return PackedStringArray()
	LapSpy.lap("side_pieces:251")
	return shared_viewers(catalogue, rooms, PackedStringArray(listed))

func inside_rooms(catalogue: MapCatalogue, edge: String) -> PackedStringArray:
	LapSpy.lap("side_pieces:254")
	var covered := covered_rooms(catalogue, edge)
	LapSpy.lap("side_pieces:255")
	if not covered.is_empty():
		LapSpy.lap("side_pieces:256")
		return covered
	LapSpy.lap("side_pieces:257")
	var rooms := PackedStringArray(sides_of(edge).map(func(face: Array) -> String: return str(face[0])))
	LapSpy.lap("side_pieces:258")
	return shared_viewers(catalogue, rooms, HouseKitCrown.owned_in(rooms))

static func shared_viewers(catalogue: MapCatalogue, rooms: PackedStringArray, owners: PackedStringArray) -> PackedStringArray:
	LapSpy.lap("side_pieces:261")
	if owners.is_empty() or rooms.size() != 2 or catalogue == null or catalogue.layout == null:
		LapSpy.lap("side_pieces:262")
		return owners
	LapSpy.lap("side_pieces:263")
	var other := 1 if rooms[0] in owners else 0
	LapSpy.lap("side_pieces:264")
	if rooms[other] in owners or rooms[1 - other] not in owners:
		LapSpy.lap("side_pieces:265")
		return owners
	LapSpy.lap("side_pieces:266")
	var layout := catalogue.layout
	LapSpy.lap("side_pieces:267")
	for id: String in rooms:
		LapSpy.lap("side_pieces:268")
		if not layout.room_table.has(id) or not BakedRooms.flag(catalogue, id, "encloses"):
			LapSpy.lap("side_pieces:269")
			return owners
	LapSpy.lap("side_pieces:270")
	if layout.frame_of(rooms[0]) != layout.frame_of(rooms[1]) or layout.storey_of(rooms[0]) != layout.storey_of(rooms[1]):
		LapSpy.lap("side_pieces:271")
		return owners
	LapSpy.lap("side_pieces:272")
	var viewers := owners.duplicate()
	LapSpy.lap("side_pieces:273")
	viewers.append(rooms[other])
	LapSpy.lap("side_pieces:274")
	return viewers

static func taken_off_with(catalogue: MapCatalogue, rooms: Array[String]) -> PackedStringArray:
	LapSpy.lap("side_pieces:277")
	var found := PackedStringArray()
	LapSpy.lap("side_pieces:278")
	if catalogue == null:
		LapSpy.lap("side_pieces:279")
		return found
	LapSpy.lap("side_pieces:280")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy.lap("side_pieces:281")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy.lap("side_pieces:282")
	if pieces == null:
		LapSpy.lap("side_pieces:283")
		return found
	LapSpy.lap("side_pieces:284")
	for room: String in rooms:
		LapSpy.lap("side_pieces:285")
		if not pieces.together.has(room):
			LapSpy.lap("side_pieces:286")
			continue
		LapSpy.lap("side_pieces:287")
		var joined: PackedStringArray = pieces.together[room]
		LapSpy.lap("side_pieces:288")
		for other: String in joined:
			LapSpy.lap("side_pieces:289")
			if not other in rooms and not other in found:
				LapSpy.lap("side_pieces:290")
				found.append(other)
	LapSpy.lap("side_pieces:291")
	return found

static func place_of(catalogue: MapCatalogue, id: String, on_layout: MapLayout = null) -> String:
	LapSpy.lap("side_pieces:294")
	var layout: MapLayout = on_layout if on_layout != null else catalogue.layout
	LapSpy.lap("side_pieces:295")
	if layout.frame_of(id) != MapLayout.WORLD:
		LapSpy.lap("side_pieces:296")
		return "local"
	LapSpy.lap("side_pieces:297")
	return "small" if layout.scale_of(id) < 1.0 - MapLayout.RECT_EPSILON else "land"

func key_of(ways: BakedEdges, id: String, side: int) -> String:
	LapSpy.lap("side_pieces:300")
	if side < 0 or side >= Grid.SIDES.size():
		LapSpy.lap("side_pieces:301")
		return ""
	LapSpy.lap("side_pieces:302")
	var own: String = "%s:%s|" % [id, Grid.SIDES[side]]
	LapSpy.lap("side_pieces:303")
	if edge_index.has(own):
		LapSpy.lap("side_pieces:304")
		return own
	LapSpy.lap("side_pieces:305")
	var edge: EdgeWay = ways.record(id, Grid.SIDES[side])
	LapSpy.lap("side_pieces:306")
	return edge.key if edge != null else ""

func use_shells(file: TileStore) -> void:
	LapSpy.lap("side_pieces:309")
	_shells = file

func shells() -> TileStore:
	LapSpy.lap("side_pieces:312")
	return _shells if _shells != null else TileStore.new()

func shell_wall_of(edge: int, role: int) -> bool:
	LapSpy.lap("side_pieces:315")
	if role < 0 or (_role_flags[role] & KIT) == 0 or _shells == null or _shells.owned.is_empty():
		LapSpy.lap("side_pieces:316")
		return false
	LapSpy.lap("side_pieces:317")
	return (room_a[edge].is_empty() or _shells.owns(room_a[edge])) and (room_b[edge].is_empty() or _shells.owns(room_b[edge]))

func shell_gap(edge: int, frame: int) -> bool:
	LapSpy.lap("side_pieces:320")
	return shell_edge(_shells, edge, frames[frame] if frame >= 0 and frame < frames.size() else "")

func rock_wall(shells: TileStore, edge: int) -> bool:
	LapSpy.lap("side_pieces:323")
	if shells == null or shells.owned.is_empty():
		LapSpy.lap("side_pieces:324")
		return false
	LapSpy.lap("side_pieces:325")
	if edge < 0 or edge >= edges.size():
		LapSpy.lap("side_pieces:326")
		push_error("SidePieces: edge %d asked for its rock wall, the table holds %d" % [edge, edges.size()])
		LapSpy.lap("side_pieces:327")
		return false
	LapSpy.lap("side_pieces:328")
	return _taken[edge] == TAKEN_ROCK_WALL

func cave_rock(shells: TileStore, edge: int) -> String:
	LapSpy.lap("side_pieces:331")
	if not rock_wall(shells, edge):
		LapSpy.lap("side_pieces:332")
		return ""
	LapSpy.lap("side_pieces:333")
	return shells.rock_of.get(room_a[edge] if shells.owns(room_a[edge]) else room_b[edge], "")

func shell_edge(shells: TileStore, edge: int, frame: String) -> bool:
	LapSpy.lap("side_pieces:336")
	if shells == null or shells.owned.is_empty() or frame.is_empty() or _taken[edge] != TAKEN_SHELL:
		LapSpy.lap("side_pieces:337")
		return false
	LapSpy.lap("side_pieces:338")
	return frame in [str(shells.frame_of.get(room_a[edge], "")), str(shells.frame_of.get(room_b[edge], ""))]

static func shell_drawn(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy.lap("side_pieces:341")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy.lap("side_pieces:342")
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	LapSpy.lap("side_pieces:343")
	if pieces == null or side < 0 or side >= Grid.SIDES.size():
		LapSpy.lap("side_pieces:344")
		return false
	LapSpy.lap("side_pieces:345")
	var key: String = pieces.key_of(ways, id, side)
	LapSpy.lap("side_pieces:346")
	return pieces.edge_index.has(key) and pieces.shell_edge(TileStore.of(catalogue), pieces.edge_index[key], str(catalogue.layout.frame_of(id)))

func drawn_side(ways: BakedEdges, id: String, side: int) -> bool:
	LapSpy.lap("side_pieces:349")
	var key: String = key_of(ways, id, side)
	LapSpy.lap("side_pieces:350")
	return not key.is_empty() and draws(key)

func kit_drawn(ways: BakedEdges, id: String, side: int) -> bool:
	LapSpy.lap("side_pieces:353")
	var key: String = key_of(ways, id, side)
	LapSpy.lap("side_pieces:354")
	return not key.is_empty() and draws(key) and kit_edges[edge_index[key]] == 1

func wall_layout(key: String) -> Array:
	LapSpy.lap("side_pieces:357")
	if not draws(key):
		LapSpy.lap("side_pieces:358")
		return []
	LapSpy.lap("side_pieces:359")
	var index: int = _walls[edge_index[key]]
	LapSpy.lap("side_pieces:360")
	return _layouts[index] if index >= 0 else []

func wall_spans(wall: Array) -> Array:
	LapSpy.lap("side_pieces:363")
	return _shapes[int(wall[0])] if not wall.is_empty() else []

func stretch_of(layout: MapLayout, key: String, id: String) -> Vector2:
	LapSpy.lap("side_pieces:366")
	if rests.has(key):
		LapSpy.lap("side_pieces:367")
		var kept := TypedRead.arr(rests, key)
		LapSpy.lap("side_pieces:368")
		return Vector2(TypedRead.num_of(kept[0]), TypedRead.num_of(kept[1]))
	LapSpy.lap("side_pieces:369")
	var faces := sides_of(key)
	LapSpy.lap("side_pieces:370")
	var first := str(faces[0][0])
	LapSpy.lap("side_pieces:371")
	if faces.size() > 1 and (not layout.room_table.has(first) or layout.frame_of(first) != layout.frame_of(id) or layout.storey_of(first) != layout.storey_of(id)):
		LapSpy.lap("side_pieces:372")
		faces.reverse()
	LapSpy.lap("side_pieces:373")
	return RectIndex.edge_stretch(layout, str(faces[0][0]), int(faces[0][1]), str(faces[1][0]) if faces.size() > 1 else "")

func way_middle(layout: MapLayout, key: String, id: String, side: int) -> Vector3:
	LapSpy.lap("side_pieces:376")
	return RectIndex.stretch_middle(layout.rect_of(id), side, stretch_of(layout, key, id))

func keys_along(ways: BakedEdges, layout: MapLayout, id: String, side: int) -> PackedStringArray:
	LapSpy.lap("side_pieces:379")
	var own := key_of(ways, id, side)
	LapSpy.lap("side_pieces:380")
	if own.is_empty() or stretch_of(layout, own, id) == RectIndex.side_span(layout.rect_of(id), side):
		LapSpy.lap("side_pieces:381")
		return PackedStringArray([own])
	LapSpy.lap("side_pieces:382")
	var keys := PackedStringArray([own])
	LapSpy.lap("side_pieces:383")
	var face := "%s:%s" % [id, Grid.SIDES[side]]
	LapSpy.lap("side_pieces:384")
	for other: String in layout.beside(id, side):
		LapSpy.lap("side_pieces:385")
		var far := "%s:%s" % [other, Grid.SIDES[(side + 2) % 4]]
		LapSpy.lap("side_pieces:386")
		for key: String in [face + "|" + far, far + "|" + face, REST + face + "|" + far, REST + far + "|" + face]:
			LapSpy.lap("side_pieces:387")
			if edge_index.has(key) and not keys.has(key):
				LapSpy.lap("side_pieces:388")
				keys.append(key)
	LapSpy.lap("side_pieces:389")
	var i := 0
	LapSpy.lap("side_pieces:390")
	while rests.has("%s%s/%s#%d" % [REST, Grid.SIDES[side], id, i]):
		LapSpy.lap("side_pieces:391")
		keys.append("%s%s/%s#%d" % [REST, Grid.SIDES[side], id, i])
		LapSpy.lap("side_pieces:392")
		i += 1
	LapSpy.lap("side_pieces:393")
	return keys

func room_spans(layout: MapLayout, key: String, id: String, side: int, spans: Array) -> Array:
	LapSpy.lap("side_pieces:396")
	return placed_spans(spans, stretch_of(layout, key, id), layout.rect_of(id), side)

static func placed_spans(spans: Array, stretch: Vector2, rect: Rect2, side: int) -> Array:
	LapSpy.lap("side_pieces:399")
	if spans.is_empty():
		LapSpy.lap("side_pieces:400")
		return spans
	LapSpy.lap("side_pieces:401")
	var half := Grid.SIZE * 0.5
	LapSpy.lap("side_pieces:402")
	var whole := RectIndex.side_span(rect, side)
	LapSpy.lap("side_pieces:403")
	var length := whole.y - whole.x
	LapSpy.lap("side_pieces:404")
	var low := half * (2.0 * (stretch.x - whole.x) / length - 1.0)
	LapSpy.lap("side_pieces:405")
	var high := half * (2.0 * (stretch.y - whole.x) / length - 1.0)
	LapSpy.lap("side_pieces:406")
	var start := low if side < 2 else -high
	LapSpy.lap("side_pieces:407")
	var end := high if side < 2 else -low
	LapSpy.lap("side_pieces:408")
	var from := float(spans[0]["from"])
	LapSpy.lap("side_pieces:409")
	var to := float(spans[-1]["to"])
	LapSpy.lap("side_pieces:410")
	var units := (stretch.y - stretch.x) * Grid.SIZE / (to - from)
	LapSpy.lap("side_pieces:411")
	var deep := units / (rect.size.x if side % 2 == 0 else rect.size.y)
	LapSpy.lap("side_pieces:412")
	if is_equal_approx(start, from) and is_equal_approx(end, to) and is_equal_approx(deep, 1.0):
		LapSpy.lap("side_pieces:413")
		return spans
	LapSpy.lap("side_pieces:414")
	var placed := spans.duplicate(true)
	LapSpy.lap("side_pieces:415")
	for span: Dictionary in placed:
		LapSpy.lap("side_pieces:416")
		for bound: String in ["from", "to"]:
			LapSpy.lap("side_pieces:417")
			var share := (float(span[bound]) - from) / (to - from)
			LapSpy.lap("side_pieces:418")
			span[bound] = start * (1.0 - share) + end * share
		LapSpy.lap("side_pieces:419")
		span["face"] = half - (half - float(span["face"])) * deep
	LapSpy.lap("side_pieces:420")
	return placed

func wall_top(wall: Array, floor: float) -> float:
	LapSpy.lap("side_pieces:423")
	var top: float = 0.0
	LapSpy.lap("side_pieces:424")
	if not wall.is_empty():
		LapSpy.lap("side_pieces:425")
		for level: Array in wall[1]:
			LapSpy.lap("side_pieces:426")
			var base: float = int(level[0]) * Grid.LEVEL_HEIGHT + int(level[1]) / 100.0
			LapSpy.lap("side_pieces:427")
			if base <= floor + STANDS_FROM:
				LapSpy.lap("side_pieces:428")
				top = maxf(top, base + int(level[2]) / 100.0 - floor)
	LapSpy.lap("side_pieces:429")
	return top

func own_wall_top(id: String, key: String, floor: float) -> float:
	LapSpy.lap("side_pieces:432")
	var top: float = 0.0
	LapSpy.lap("side_pieces:433")
	if not draws(key):
		LapSpy.lap("side_pieces:434")
		return top
	LapSpy.lap("side_pieces:435")
	var edge: int = edge_index[key]
	LapSpy.lap("side_pieces:436")
	var post: int = roles.find(POST)
	LapSpy.lap("side_pieces:437")
	for tile_key: Vector4i in tiles_of_room(id):
		LapSpy.lap("side_pieces:438")
		var span := span_of_tile(tile_key)
		LapSpy.lap("side_pieces:439")
		for row: int in range(first_row(span, edge), span.x + span.y):
			LapSpy.lap("side_pieces:440")
			if data.decode_u32(row * RECORD + 17) != edge:
				LapSpy.lap("side_pieces:441")
				break
			LapSpy.lap("side_pieces:442")
			var role: int = data[row * RECORD + 1] & ROLE_MASK
			LapSpy.lap("side_pieces:443")
			var base: float = tile_key.y * Grid.LEVEL_HEIGHT + foot_of_row(row)
			LapSpy.lap("side_pieces:444")
			if role != post and _role_flags[role] & (KIT | PLAIN) and base <= floor + STANDS_FROM:
				LapSpy.lap("side_pieces:445")
				top = maxf(top, tile_key.y * Grid.LEVEL_HEIGHT + top_of_row(row) - floor)
	LapSpy.lap("side_pieces:446")
	return top

func own_wall_runs(layout: MapLayout, id: String, key: String, floor: float, covered: bool = false) -> Array:
	LapSpy.lap("side_pieces:449")
	var stood: Array[Array] = []
	LapSpy.lap("side_pieces:450")
	if not draws(key):
		LapSpy.lap("side_pieces:451")
		return stood
	LapSpy.lap("side_pieces:452")
	var edge: int = edge_index[key]
	LapSpy.lap("side_pieces:453")
	var post: int = roles.find(POST)
	LapSpy.lap("side_pieces:454")
	var door: int = roles.find("kit_door")
	LapSpy.lap("side_pieces:455")
	var doorways: Array[Vector2] = []
	LapSpy.lap("side_pieces:456")
	var side: int = -1
	LapSpy.lap("side_pieces:457")
	for face: Array in sides_of(key):
		LapSpy.lap("side_pieces:458")
		if str(face[0]) == id:
			LapSpy.lap("side_pieces:459")
			side = int(face[1])
	LapSpy.lap("side_pieces:460")
	if side < 0:
		LapSpy.lap("side_pieces:461")
		return stood
	LapSpy.lap("side_pieces:462")
	var normal := RectIndex.side_normal(side)
	LapSpy.lap("side_pieces:463")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy.lap("side_pieces:464")
	var room := RectIndex.room_transform(layout, id, layout.frame_of(id), Vector3i(0, 0, layout.cell_of(id).z))
	LapSpy.lap("side_pieces:465")
	var into := room.affine_inverse()
	LapSpy.lap("side_pieces:466")
	var stretched: float = (room.basis * tangent).length()
	LapSpy.lap("side_pieces:467")
	var rows: Array[Vector4] = []
	LapSpy.lap("side_pieces:468")
	var marks: Array[float] = []
	LapSpy.lap("side_pieces:469")
	var half := Grid.SIZE * 0.5
	LapSpy.lap("side_pieces:470")
	for tile_key: Vector4i in tiles_of_room(id):
		LapSpy.lap("side_pieces:471")
		var span := span_of_tile(tile_key)
		LapSpy.lap("side_pieces:472")
		for row: int in range(first_row(span, edge), span.x + span.y):
			LapSpy.lap("side_pieces:473")
			if data.decode_u32(row * RECORD + 17) != edge:
				LapSpy.lap("side_pieces:474")
				break
			LapSpy.lap("side_pieces:475")
			var role: int = data[row * RECORD + 1] & ROLE_MASK
			LapSpy.lap("side_pieces:476")
			if role == post or (role != door and _role_flags[role] & (KIT | PLAIN) == 0):
				LapSpy.lap("side_pieces:477")
				continue
			LapSpy.lap("side_pieces:478")
			var at := Vector3(tile_key.z * TILE + data.decode_u16(row * RECORD + 2) / 65535.0 * TILE, 0.0,
				-tile_key.w * TILE - data.decode_u16(row * RECORD + 4) / 65535.0 * TILE)
			LapSpy.lap("side_pieces:480")
			var along: float = (into * at).dot(tangent)
			LapSpy.lap("side_pieces:481")
			var reach: float = width_of_row(row) * 0.5 / stretched
			LapSpy.lap("side_pieces:482")
			var from: float = snappedf(clampf(along - reach, -half, half), 0.05)
			LapSpy.lap("side_pieces:483")
			var to: float = snappedf(clampf(along + reach, -half, half), 0.05)
			LapSpy.lap("side_pieces:484")
			if to > from and role == door and covered:
				LapSpy.lap("side_pieces:485")
				doorways.append(Vector2(from, to))
			elif to > from:
				LapSpy.lap("side_pieces:487")
				rows.append(Vector4(from, to, tile_key.y * Grid.LEVEL_HEIGHT + foot_of_row(row) - floor, tile_key.y * Grid.LEVEL_HEIGHT + top_of_row(row) - floor))
				LapSpy.lap("side_pieces:488")
				marks.append_array([from, to])
	LapSpy.lap("side_pieces:489")
	rows.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.z < b.z)
	LapSpy.lap("side_pieces:490")
	marks.sort()
	LapSpy.lap("side_pieces:491")
	for i: int in range(marks.size() - 1):
		LapSpy.lap("side_pieces:492")
		var middle: float = (marks[i] + marks[i + 1]) * 0.5
		LapSpy.lap("side_pieces:493")
		var top: float = 0.0
		LapSpy.lap("side_pieces:494")
		for row: Vector4 in rows:
			LapSpy.lap("side_pieces:495")
			if row.x <= middle and middle <= row.y and row.z <= maxf(top, STANDS_FROM) + STANDS_FROM:
				LapSpy.lap("side_pieces:496")
				top = maxf(top, row.w)
		LapSpy.lap("side_pieces:497")
		if marks[i + 1] <= marks[i] or top <= 0.0:
			LapSpy.lap("side_pieces:498")
			continue
		LapSpy.lap("side_pieces:499")
		if not stood.is_empty() and stood.back()[1] == marks[i] and is_equal_approx(stood.back()[2], top):
			LapSpy.lap("side_pieces:500")
			stood.back()[1] = marks[i + 1]
		else:
			LapSpy.lap("side_pieces:502")
			stood.append([marks[i], marks[i + 1], top])
	LapSpy.lap("side_pieces:503")
	for i: int in range(stood.size() - 1, 0, -1):
		LapSpy.lap("side_pieces:504")
		var hole := Vector2(stood[i - 1][1], stood[i][0])
		LapSpy.lap("side_pieces:505")
		for doorway: Vector2 in doorways:
			LapSpy.lap("side_pieces:506")
			if hole.y > hole.x and doorway.x < hole.y and doorway.y > hole.x:
				LapSpy.lap("side_pieces:507")
				stood.insert(i, [hole.x, hole.y, minf(stood[i - 1][2], stood[i][2])])
				LapSpy.lap("side_pieces:508")
				break
	LapSpy.lap("side_pieces:509")
	return stood

func first_row(span: Vector2i, edge: int) -> int:
	LapSpy.lap("side_pieces:512")
	var low: int = span.x
	LapSpy.lap("side_pieces:513")
	var high: int = span.x + span.y
	LapSpy.lap("side_pieces:514")
	while low < high:
		LapSpy.lap("side_pieces:515")
		var middle: int = (low + high) >> 1
		LapSpy.lap("side_pieces:516")
		if data.decode_u32(middle * RECORD + 17) < edge:
			LapSpy.lap("side_pieces:517")
			low = middle + 1
		else:
			LapSpy.lap("side_pieces:519")
			high = middle
	LapSpy.lap("side_pieces:520")
	return low

func wall_foot(wall: Array, floor: float) -> float:
	LapSpy.lap("side_pieces:523")
	var foot: float = INF
	LapSpy.lap("side_pieces:524")
	if not wall.is_empty():
		LapSpy.lap("side_pieces:525")
		for level: Array in wall[1]:
			LapSpy.lap("side_pieces:526")
			var base: float = int(level[0]) * Grid.LEVEL_HEIGHT + int(level[1]) / 100.0
			LapSpy.lap("side_pieces:527")
			if base <= floor + STANDS_FROM:
				LapSpy.lap("side_pieces:528")
				foot = minf(foot, base - floor)
	LapSpy.lap("side_pieces:529")
	return foot

## The heights each course of `wall` stands between, over `floor`, lowest first.
func wall_heights(wall: Array, floor: float) -> Array[Vector2]:
	LapSpy.lap("side_pieces:533")
	var heights: Array[Vector2] = []
	LapSpy.lap("side_pieces:534")
	if not wall.is_empty():
		LapSpy.lap("side_pieces:535")
		for level: Array in wall[1]:
			LapSpy.lap("side_pieces:536")
			var base: float = int(level[0]) * Grid.LEVEL_HEIGHT + int(level[1]) / 100.0
			LapSpy.lap("side_pieces:537")
			heights.append(Vector2(base, base + int(level[2]) / 100.0) - Vector2.ONE * floor)
	LapSpy.lap("side_pieces:538")
	heights.sort()
	LapSpy.lap("side_pieces:539")
	return heights

func kit_way(ways: BakedEdges, id: String, side: int) -> String:
	LapSpy.lap("side_pieces:542")
	var key: String = key_of(ways, id, side)
	LapSpy.lap("side_pieces:543")
	if key.is_empty() or not draws(key) or kit_edges[edge_index[key]] == 0:
		LapSpy.lap("side_pieces:544")
		return ""
	LapSpy.lap("side_pieces:545")
	var row: Array = entrances.get(key, [])
	LapSpy.lap("side_pieces:546")
	var name: String = str(row[3]) if row.size() > 3 else ""
	LapSpy.lap("side_pieces:547")
	return name.trim_prefix("kit:") if not name.is_empty() else "-"

func stands_in_earth(edge: String) -> bool:
	LapSpy.lap("side_pieces:550")
	var record := TypedRead.arr(ring_rows, edge)
	LapSpy.lap("side_pieces:551")
	return not record.is_empty() and str(record[0]) != "stone"

static func ring_boundaries(ring: Dictionary) -> Dictionary:
	LapSpy.lap("side_pieces:554")
	var faces := {}
	LapSpy.lap("side_pieces:555")
	for edge: String in ring:
		LapSpy.lap("side_pieces:556")
		var record := TypedRead.arr(ring, edge)
		LapSpy.lap("side_pieces:557")
		if record.size() < 6 or record[0] != "stone" or not str(record[1]).is_empty() or not bool(record[3]):
			LapSpy.lap("side_pieces:558")
			continue
		LapSpy.lap("side_pieces:559")
		var flank := str(record[5])
		LapSpy.lap("side_pieces:560")
		faces[edge if flank.is_empty() else flank] = [edge, bool(record[2]), str(record[4])]
	LapSpy.lap("side_pieces:561")
	return faces

func read(path: String) -> bool:
	LapSpy.lap("side_pieces:564")
	var began: int = Time.get_ticks_msec()
	LapSpy.lap("side_pieces:565")
	loaded = false
	LapSpy.lap("side_pieces:566")
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	LapSpy.lap("side_pieces:567")
	if packed.size() < 9:
		LapSpy.lap("side_pieces:568")
		reason = "cannot read " + path
		LapSpy.lap("side_pieces:569")
		return false
	LapSpy.lap("side_pieces:570")
	var raw: PackedByteArray
	LapSpy.lap("side_pieces:571")
	match char(packed[0]):
		"Z":
			LapSpy.lap("side_pieces:573")
			var frame: PackedByteArray = packed.slice(1)
			LapSpy.lap("side_pieces:574")
			var size: int = FrameLandFile.zstd_size(frame)
			LapSpy.lap("side_pieces:575")
			if size <= 0:
				LapSpy.lap("side_pieces:576")
				reason = path + ": the zstd frame does not say its size"
				LapSpy.lap("side_pieces:577")
				return false
			LapSpy.lap("side_pieces:578")
			raw = frame.decompress(size, FileAccess.COMPRESSION_ZSTD)
		"D": raw = packed.slice(1).decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE)
		_:
			LapSpy.lap("side_pieces:581")
			reason = path + ": unknown codec " + char(packed[0])
			LapSpy.lap("side_pieces:582")
			return false
	LapSpy.lap("side_pieces:583")
	return from_raw(raw, began)


func from_raw(raw: PackedByteArray, began: int = -1) -> bool:
	LapSpy.lap("side_pieces:587")
	loaded = false
	LapSpy.lap("side_pieces:588")
	if began < 0:
		LapSpy.lap("side_pieces:589")
		began = Time.get_ticks_msec()
	LapSpy.lap("side_pieces:590")
	if raw.size() < 8 or raw.slice(0, 4).get_string_from_ascii() != "SIDP":
		LapSpy.lap("side_pieces:591")
		reason = "not a side pieces file"
		LapSpy.lap("side_pieces:592")
		return false
	LapSpy.lap("side_pieces:593")
	var head_size: int = raw.decode_u32(4)
	LapSpy.lap("side_pieces:594")
	var head: Variant = JSON.parse_string(raw.slice(8, 8 + head_size).get_string_from_utf8())
	LapSpy.lap("side_pieces:595")
	if not head is Dictionary or int((head as Dictionary).get("schema", 0)) != SCHEMA:
		LapSpy.lap("side_pieces:596")
		reason = "unknown header or schema"
		LapSpy.lap("side_pieces:597")
		return false
	LapSpy.lap("side_pieces:598")
	var header: Dictionary = head
	LapSpy.lap("side_pieces:599")
	if not header.get("inside_only") is Dictionary:
		LapSpy.lap("side_pieces:600")
		reason = "the header has no `inside_only` table (MAPEDIT.971 added it): rebake it"
		LapSpy.lap("side_pieces:601")
		return false
	LapSpy.lap("side_pieces:602")
	meshes = PackedStringArray(header.get("meshes", []))
	LapSpy.lap("side_pieces:603")
	roles = PackedStringArray(header.get("roles", []))
	LapSpy.lap("side_pieces:604")
	edges = PackedStringArray(header.get("edges", []))
	LapSpy.lap("side_pieces:605")
	count = int(header.get("count", 0))
	LapSpy.lap("side_pieces:606")
	var end: int = 8 + head_size + count * RECORD
	LapSpy.lap("side_pieces:607")
	data = raw.slice(8 + head_size, end)
	LapSpy.lap("side_pieces:608")
	if data.size() != count * RECORD:
		LapSpy.lap("side_pieces:609")
		reason = "records are %d bytes, the header says %d pieces" % [data.size(), count]
		LapSpy.lap("side_pieces:610")
		return false
	LapSpy.lap("side_pieces:611")
	if not header.get("side_index") is Dictionary:
		LapSpy.lap("side_pieces:612")
		reason = "missing side index, rebake side pieces"
		LapSpy.lap("side_pieces:613")
		return false
	LapSpy.lap("side_pieces:614")
	frames = PackedStringArray(header.get("frames", [""]))
	LapSpy.lap("side_pieces:615")
	if not _read_index(header["side_index"], header.get("tiles", [])):
		LapSpy.lap("side_pieces:616")
		return false
	LapSpy.lap("side_pieces:617")
	entrances = header.get("entrances", {}) as Dictionary if header.get("entrances", {}) is Dictionary else {}
	LapSpy.lap("side_pieces:618")
	ring_houses = TypedRead.dict(header, "ring_houses")
	LapSpy.lap("side_pieces:619")
	ring_rows = TypedRead.dict(header, "ring")
	LapSpy.lap("side_pieces:620")
	ring_faces = ring_boundaries(ring_rows)
	LapSpy.lap("side_pieces:621")
	arches.clear()
	LapSpy.lap("side_pieces:622")
	for key: Variant in header.get("arches", []):
		LapSpy.lap("side_pieces:623")
		arches[str(key)] = true
	LapSpy.lap("side_pieces:624")
	interface = PackedStringArray(header.get("interface", []))
	LapSpy.lap("side_pieces:625")
	interface_edges.clear()
	LapSpy.lap("side_pieces:626")
	for key: String in interface:
		LapSpy.lap("side_pieces:627")
		interface_edges[key] = true
	LapSpy.lap("side_pieces:628")
	land_edges = PackedStringArray(header.get("land", []))
	LapSpy.lap("side_pieces:629")
	var kits: Dictionary = header.get("kits", {}) as Dictionary if header.get("kits", {}) is Dictionary else {}
	LapSpy.lap("side_pieces:630")
	kit_meshes = kits.get("meshes", {}) as Dictionary if kits.get("meshes", {}) is Dictionary else {}
	LapSpy.lap("side_pieces:631")
	for name: String in kit_meshes:
		LapSpy.lap("side_pieces:632")
		var row: Dictionary = kit_meshes[name]
		LapSpy.lap("side_pieces:633")
		if bool(row.get("box", false)) and not row.has("look") and name.begins_with("kit:look/") and name.get_slice_count("/") == 3:
			LapSpy.lap("side_pieces:634")
			row["look"] = name.get_slice("/", 1)
			LapSpy.lap("side_pieces:635")
			row["piece"] = name.get_slice("/", 2).trim_suffix(":box")
			LapSpy.lap("side_pieces:636")
			row["path"] = ""
	LapSpy.lap("side_pieces:637")
	kit_looks = kits.get("looks", []) as Array if kits.get("looks", []) is Array else []
	LapSpy.lap("side_pieces:638")
	held = header.get("held", {}) as Dictionary if header.get("held", {}) is Dictionary else {}
	LapSpy.lap("side_pieces:639")
	rests = TypedRead.dict(header, "rests").merged(TypedRead.dict(header, "split_spans"))
	LapSpy.lap("side_pieces:640")
	inside_only = header.get("inside_only", {}) as Dictionary if header.get("inside_only", {}) is Dictionary else {}
	LapSpy.lap("side_pieces:641")
	concealed_frames = header.get("concealed_frames", {}) as Dictionary if header.get("concealed_frames", {}) is Dictionary else {}
	LapSpy.lap("side_pieces:642")
	frame_ways = TypedRead.dict(header, "frame_ways")
	LapSpy.lap("side_pieces:643")
	together.clear()
	LapSpy.lap("side_pieces:644")
	for key: Variant in inside_only:
		LapSpy.lap("side_pieces:645")
		var listed: Array = inside_only[key] as Array if inside_only[key] is Array else []
		LapSpy.lap("side_pieces:646")
		for room: Variant in listed:
			LapSpy.lap("side_pieces:647")
			var joined: PackedStringArray = together[str(room)] if together.has(str(room)) else PackedStringArray()
			LapSpy.lap("side_pieces:648")
			for other: Variant in listed:
				LapSpy.lap("side_pieces:649")
				if not str(other) in joined:
					LapSpy.lap("side_pieces:650")
					joined.append(str(other))
			LapSpy.lap("side_pieces:651")
			together[str(room)] = joined
	LapSpy.lap("side_pieces:652")
	over_wall = header.get("over_wall", {}) as Dictionary if header.get("over_wall", {}) is Dictionary else {}
	LapSpy.lap("side_pieces:653")
	room_drawn = PackedStringArray()
	LapSpy.lap("side_pieces:654")
	for reason: Variant in (header.get("room_drawn", []) as Array if header.get("room_drawn", []) is Array else []):
		LapSpy.lap("side_pieces:655")
		room_drawn.append(str(reason))
	LapSpy.lap("side_pieces:656")
	loaded = true
	LapSpy.lap("side_pieces:657")
	reason = ""
	LapSpy.lap("side_pieces:658")
	load_ms = Time.get_ticks_msec() - began
	LapSpy.lap("side_pieces:659")
	return true

func _read_index(index: Dictionary, rows: Array) -> bool:
	LapSpy.lap("side_pieces:662")
	for field: String in ["flags", "shell", "role_flags", "walls", "tile_edges", "layouts", "shapes"]:
		LapSpy.lap("side_pieces:663")
		if not index.get(field, []) is Array:
			LapSpy.lap("side_pieces:664")
			reason = "invalid side index " + field
			LapSpy.lap("side_pieces:665")
			return false
	LapSpy.lap("side_pieces:666")
	var flags := PackedByteArray(index.get("flags", []))
	LapSpy.lap("side_pieces:667")
	_taken = PackedByteArray(index.get("shell", []))
	LapSpy.lap("side_pieces:668")
	_role_flags = PackedByteArray(index.get("role_flags", []))
	LapSpy.lap("side_pieces:669")
	_walls = PackedInt32Array(index.get("walls", []))
	LapSpy.lap("side_pieces:670")
	_layouts = index.get("layouts", [])
	LapSpy.lap("side_pieces:671")
	_shapes = index.get("shapes", [])
	LapSpy.lap("side_pieces:672")
	var tile_edges: Array = index.get("tile_edges", [])
	LapSpy.lap("side_pieces:673")
	if _role_flags.size() != roles.size() or flags.size() != edges.size() or _taken.size() != edges.size() or _walls.size() != edges.size() or tile_edges.size() != rows.size():
		LapSpy.lap("side_pieces:674")
		reason = "side index does not match edges or tiles"
		LapSpy.lap("side_pieces:675")
		return false
	LapSpy.lap("side_pieces:676")
	for shape: Variant in _shapes:
		LapSpy.lap("side_pieces:677")
		if not shape is Array or shape.is_empty():
			LapSpy.lap("side_pieces:678")
			reason = "invalid wall spans"
			LapSpy.lap("side_pieces:679")
			return false
		LapSpy.lap("side_pieces:680")
		for span: Variant in shape:
			LapSpy.lap("side_pieces:681")
			if not span is Dictionary or not span.has_all(["kind", "from", "to", "face", "top"]):
				LapSpy.lap("side_pieces:682")
				reason = "invalid wall span"
				LapSpy.lap("side_pieces:683")
				return false
	LapSpy.lap("side_pieces:684")
	for wall: Variant in _layouts:
		LapSpy.lap("side_pieces:685")
		if not wall is Array or wall.size() != 2 or int(wall[0]) < 0 or int(wall[0]) >= _shapes.size() or not wall[1] is Array:
			LapSpy.lap("side_pieces:686")
			reason = "invalid wall layout"
			LapSpy.lap("side_pieces:687")
			return false
		LapSpy.lap("side_pieces:688")
		for level: Variant in wall[1]:
			LapSpy.lap("side_pieces:689")
			if not level is Array or level.size() != 3:
				LapSpy.lap("side_pieces:690")
				reason = "invalid wall height"
				LapSpy.lap("side_pieces:691")
				return false
	LapSpy.lap("side_pieces:692")
	closed.resize(edges.size())
	LapSpy.lap("side_pieces:693")
	joined.resize(edges.size())
	LapSpy.lap("side_pieces:694")
	kit_edges.resize(edges.size())
	LapSpy.lap("side_pieces:695")
	plain_edges.resize(edges.size())
	LapSpy.lap("side_pieces:696")
	edge_index.clear()
	LapSpy.lap("side_pieces:697")
	room_a.resize(edges.size())
	LapSpy.lap("side_pieces:698")
	room_b.resize(edges.size())
	LapSpy.lap("side_pieces:699")
	_lit.resize(edges.size())
	LapSpy.lap("side_pieces:700")
	_lit.fill(0)
	LapSpy.lap("side_pieces:701")
	for i: int in range(edges.size()):
		LapSpy.lap("side_pieces:702")
		closed[i] = int(bool(flags[i] & CLOSED))
		LapSpy.lap("side_pieces:703")
		joined[i] = int(bool(flags[i] & JOINED))
		LapSpy.lap("side_pieces:704")
		kit_edges[i] = int(bool(flags[i] & KIT))
		LapSpy.lap("side_pieces:705")
		plain_edges[i] = int(bool(flags[i] & PLAIN))
		LapSpy.lap("side_pieces:706")
		if _walls[i] < -1 or _walls[i] >= _layouts.size() or (_walls[i] >= 0) != bool(flags[i] & (KIT | PLAIN)):
			LapSpy.lap("side_pieces:707")
			reason = "invalid wall index"
			LapSpy.lap("side_pieces:708")
			return false
		LapSpy.lap("side_pieces:709")
		edge_index[edges[i]] = i
		LapSpy.lap("side_pieces:710")
		var rooms: PackedStringArray = rooms_of(edges[i])
		LapSpy.lap("side_pieces:711")
		room_a[i] = rooms[0]
		LapSpy.lap("side_pieces:712")
		room_b[i] = rooms[1]
	LapSpy.lap("side_pieces:713")
	return _read_tiles(rows, tile_edges)

func _read_tiles(rows: Array, tile_edges: Array) -> bool:
	LapSpy.lap("side_pieces:716")
	tiles.clear()
	LapSpy.lap("side_pieces:717")
	frame_tiles.clear()
	LapSpy.lap("side_pieces:718")
	_room_tiles.clear()
	LapSpy.lap("side_pieces:719")
	_posts.clear()
	LapSpy.lap("side_pieces:720")
	for i: int in range(rows.size()):
		LapSpy.lap("side_pieces:721")
		if not rows[i] is Array or rows[i].size() < 4 or not tile_edges[i] is Array:
			LapSpy.lap("side_pieces:722")
			reason = "invalid side tile"
			LapSpy.lap("side_pieces:723")
			return false
		LapSpy.lap("side_pieces:724")
		var row: Array = rows[i]
		LapSpy.lap("side_pieces:725")
		var key := Vector4i(int(row[4]) if row.size() > 5 else 0, int(row[5]) if row.size() > 5 else 0, int(row[0]), int(row[1]))
		LapSpy.lap("side_pieces:726")
		var span := Vector2i(int(row[2]), int(row[3]))
		LapSpy.lap("side_pieces:727")
		if key.x != 0 or key.y != 0:
			LapSpy.lap("side_pieces:728")
			frame_tiles[key] = span
		else:
			LapSpy.lap("side_pieces:730")
			tiles[Vector2i(key.z, key.w)] = span
		LapSpy.lap("side_pieces:731")
		for value: Variant in tile_edges[i]:
			LapSpy.lap("side_pieces:732")
			var edge: int = int(value)
			LapSpy.lap("side_pieces:733")
			if edge < 0 or edge >= edges.size():
				LapSpy.lap("side_pieces:734")
				reason = "invalid tile edge"
				LapSpy.lap("side_pieces:735")
				return false
			LapSpy.lap("side_pieces:736")
			add_room_tile(room_a[edge], key)
			LapSpy.lap("side_pieces:737")
			add_room_tile(room_b[edge], key)
	LapSpy.lap("side_pieces:738")
	return true

func tiles_of_room(room: String) -> Dictionary:
	LapSpy.lap("side_pieces:741")
	return _room_tiles.get(room, {})

func forget_tiles_of(room: String) -> void:
	LapSpy.lap("side_pieces:744")
	_room_tiles.erase(room)

func add_room_tile(room: String, key: Vector4i) -> void:
	LapSpy.lap("side_pieces:747")
	if room.is_empty():
		LapSpy.lap("side_pieces:748")
		return
	LapSpy.lap("side_pieces:749")
	if not _room_tiles.has(room):
		LapSpy.lap("side_pieces:750")
		_room_tiles[room] = {}
	LapSpy.lap("side_pieces:751")
	(_room_tiles[room] as Dictionary)[key] = true

func lit(edge: int, map: MapCatalogue) -> bool:
	LapSpy.lap("side_pieces:754")
	if map == null:
		LapSpy.lap("side_pieces:755")
		return true
	LapSpy.lap("side_pieces:756")
	var known: int = _lit[edge]
	LapSpy.lap("side_pieces:757")
	if known == 0:
		LapSpy.lap("side_pieces:758")
		known = 1 if BuildingIndex.outer_edge_stands(houses_lit(map), room_a[edge], room_b[edge]) or lit_from(map, room_a[edge], room_b[edge]) or lit_from(map, room_b[edge], room_a[edge]) else 2
		LapSpy.lap("side_pieces:759")
		_lit[edge] = known
	LapSpy.lap("side_pieces:760")
	return known == 1

func lit_from(map: MapCatalogue, room: String, beyond: String) -> bool:
	LapSpy.lap("side_pieces:763")
	return map.drawn(room) and not (_away.has(beyond) and BakedRooms.sky(map, room) == BakedRooms.OPEN)

func stands(edge: int, map: MapCatalogue) -> bool:
	LapSpy.lap("side_pieces:766")
	return closed[edge] == 1 and lit(edge, map)

func drawn_with(edge: int, map: MapCatalogue, body: String) -> bool:
	LapSpy.lap("side_pieces:769")
	return map == null or body.is_empty() or on_storey_of(edge, map, body)

func seen_outside(edge: int, map: MapCatalogue) -> bool:
	LapSpy.lap("side_pieces:772")
	return on_storey_of(edge, map, "")

func on_storey_of(edge: int, map: MapCatalogue, body: String) -> bool:
	LapSpy.lap("side_pieces:775")
	if map.layout.lifted.subs.is_empty():
		LapSpy.lap("side_pieces:776")
		return true
	LapSpy.lap("side_pieces:777")
	return StoreyRead.drawn_with(map.layout, room_a[edge], body) \
		or (not room_b[edge].is_empty() and StoreyRead.drawn_with(map.layout, room_b[edge], body))

func houses_lit(map: MapCatalogue) -> Dictionary:
	LapSpy.lap("side_pieces:781")
	if not _houses_read:
		LapSpy.lap("side_pieces:782")
		_houses = BuildingIndex.standing(map)
		LapSpy.lap("side_pieces:783")
		_away = HouseReach.rooms_away(map)
		LapSpy.lap("side_pieces:784")
		_houses_read = true
	LapSpy.lap("side_pieces:785")
	return _houses

func forget_lit() -> void:
	LapSpy.lap("side_pieces:788")
	_lit.fill(0)
	LapSpy.lap("side_pieces:789")
	_houses_read = false

func exclude(key: String) -> void:
	LapSpy.lap("side_pieces:792")
	var at: int = edge_index.get(key, -1)
	LapSpy.lap("side_pieces:793")
	if at >= 0:
		LapSpy.lap("side_pieces:794")
		closed[at] = 0

func draws(key: String) -> bool:
	LapSpy.lap("side_pieces:797")
	var at: int = edge_index.get(key, -1)
	LapSpy.lap("side_pieces:798")
	return loaded and at >= 0 and closed[at] == 1

func lent(key: String) -> bool:
	LapSpy.lap("side_pieces:801")
	return str(held.get(key, "")) == LENT

func piece(tile: Vector2i, at: int) -> Dictionary:
	LapSpy.lap("side_pieces:804")
	var offset: int = at * RECORD
	LapSpy.lap("side_pieces:805")
	return {
		"mesh": meshes[data.decode_u16(offset + MESH_AT)], "role": roles[data[offset + 1] & ROLE_MASK], "closes": data[offset + 1] & CLOSES_BIT != 0,
		"x": tile.x * TILE + data.decode_u16(offset + 2) / 65535.0 * TILE,
		"y": tile.y * TILE + data.decode_u16(offset + 4) / 65535.0 * TILE,
		"z": data.decode_s16(offset + 6) / 100.0, "yaw": data.decode_u16(offset + 8) / 65535.0 * TAU,
		"w": data.decode_u16(offset + 10) / 100.0, "h": data.decode_u16(offset + 12) / 100.0,
		"colour": Color8(data[offset + 14], data[offset + 15], data[offset + 16]), "edge": edges[data.decode_u32(offset + 17)],
		"variant": data[offset]}

func entrance_of(ways: BakedEdges, id: String, side: int) -> Vector2:
	LapSpy.lap("side_pieces:815")
	var key: String = key_of(ways, id, side)
	LapSpy.lap("side_pieces:816")
	if key.is_empty() or not draws(key) or not entrances.has(key):
		LapSpy.lap("side_pieces:817")
		return Vector2(NAN, NAN)
	LapSpy.lap("side_pieces:818")
	var row: Array = entrances[key]
	LapSpy.lap("side_pieces:819")
	if str(row[2]) == "model":
		LapSpy.lap("side_pieces:820")
		return Vector2(NAN, 0.0)
	LapSpy.lap("side_pieces:821")
	var along: float = float(row[5]) if row.size() > 5 and room_b[edge_index[key]] == id else float(row[0])
	LapSpy.lap("side_pieces:822")
	return Vector2(along * (-1.0 if side % 2 == 0 else 1.0), float(row[1]))

func arch_stands(ways: BakedEdges, id: String, side: int) -> bool:
	LapSpy.lap("side_pieces:825")
	var key: String = key_of(ways, id, side)
	LapSpy.lap("side_pieces:826")
	return not key.is_empty() and arches.has(key)

func span_of_tile(tile_key: Vector4i) -> Vector2i:
	LapSpy.lap("side_pieces:829")
	if tile_key.x != 0 or tile_key.y != 0:
		LapSpy.lap("side_pieces:830")
		return frame_tiles.get(tile_key, Vector2i.ZERO)
	LapSpy.lap("side_pieces:831")
	return tiles.get(Vector2i(tile_key.z, tile_key.w), Vector2i.ZERO)

static func standing_in(catalogue: MapCatalogue, id: String) -> Dictionary[String, PackedVector3Array]:
	LapSpy.lap("side_pieces:834")
	var result: Dictionary[String, PackedVector3Array] = {}
	LapSpy.lap("side_pieces:835")
	if id.is_empty() or catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		LapSpy.lap("side_pieces:836")
		return result
	LapSpy.lap("side_pieces:837")
	if not BakedEdges.stands(catalogue):
		LapSpy.lap("side_pieces:838")
		return result
	LapSpy.lap("side_pieces:839")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy.lap("side_pieces:840")
	var pieces: SidePieces = null
	LapSpy.lap("side_pieces:841")
	if ways != null:
		LapSpy.lap("side_pieces:842")
		pieces = ways.bake_pieces as SidePieces if ways.bake_pieces is SidePieces else (of(ways) if ways.loaded() else null)
	LapSpy.lap("side_pieces:843")
	if pieces == null or not pieces.loaded:
		LapSpy.lap("side_pieces:844")
		return result
	LapSpy.lap("side_pieces:845")
	var layout: MapLayout = catalogue.layout
	LapSpy.lap("side_pieces:846")
	var frame_idx: int = pieces.frames.find(str(layout.frame_of(id)))
	LapSpy.lap("side_pieces:847")
	if frame_idx < 0:
		LapSpy.lap("side_pieces:848")
		return result
	LapSpy.lap("side_pieces:849")
	var storey: int = layout.storey_of(id)
	LapSpy.lap("side_pieces:850")
	var rect: Rect2 = layout.rect_of(id)
	LapSpy.lap("side_pieces:851")
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		LapSpy.lap("side_pieces:852")
		return result
	LapSpy.lap("side_pieces:853")
	var relief: float = maxf(layout.ground.relief_scale(id), 0.01) if layout.ground != null else 1.0
	LapSpy.lap("side_pieces:854")
	var scale_x: float = rect.size.x * relief
	LapSpy.lap("side_pieces:855")
	var scale_y: float = rect.size.y * relief
	LapSpy.lap("side_pieces:856")
	var centre := Vector2(rect.get_center().x, rect.get_center().y) * Grid.SIZE
	LapSpy.lap("side_pieces:857")
	var min_x: float = rect.position.x * Grid.SIZE - STANDING_WIDEST
	LapSpy.lap("side_pieces:858")
	var max_x: float = rect.end.x * Grid.SIZE + STANDING_WIDEST
	LapSpy.lap("side_pieces:859")
	var min_y: float = rect.position.y * Grid.SIZE - STANDING_WIDEST
	LapSpy.lap("side_pieces:860")
	var max_y: float = rect.end.y * Grid.SIZE + STANDING_WIDEST
	LapSpy.lap("side_pieces:861")
	var floor_y: float = layout.ground.stand_height(id) if layout.ground != null else float(storey) * Grid.LEVEL_HEIGHT
	LapSpy.lap("side_pieces:862")
	var storey_y: float = float(storey) * Grid.LEVEL_HEIGHT
	LapSpy.lap("side_pieces:863")
	var tx0: int = int(floorf(min_x / TILE))
	LapSpy.lap("side_pieces:864")
	var tx1: int = int(floorf(max_x / TILE))
	LapSpy.lap("side_pieces:865")
	var ty0: int = int(floorf(min_y / TILE))
	LapSpy.lap("side_pieces:866")
	var ty1: int = int(floorf(max_y / TILE))
	LapSpy.lap("side_pieces:867")
	var data: PackedByteArray = pieces.data
	LapSpy.lap("side_pieces:868")
	for tx: int in range(tx0, tx1 + 1):
		LapSpy.lap("side_pieces:869")
		for ty: int in range(ty0, ty1 + 1):
			LapSpy.lap("side_pieces:870")
			var span: Vector2i = pieces.span_of_tile(Vector4i(frame_idx, storey, tx, ty))
			LapSpy.lap("side_pieces:871")
			if span.y <= 0:
				LapSpy.lap("side_pieces:872")
				continue
			LapSpy.lap("side_pieces:873")
			var tile_x: float = float(tx) * TILE
			LapSpy.lap("side_pieces:874")
			var tile_y: float = float(ty) * TILE
			LapSpy.lap("side_pieces:875")
			for row: int in range(span.x, span.x + span.y):
				LapSpy.lap("side_pieces:876")
				var offset: int = row * RECORD
				LapSpy.lap("side_pieces:877")
				var px: float = tile_x + data.decode_u16(offset + 2) / 65535.0 * TILE
				LapSpy.lap("side_pieces:878")
				if px < min_x or px > max_x:
					LapSpy.lap("side_pieces:879")
					continue
				LapSpy.lap("side_pieces:880")
				var py: float = tile_y + data.decode_u16(offset + 4) / 65535.0 * TILE
				LapSpy.lap("side_pieces:881")
				if py < min_y or py > max_y:
					LapSpy.lap("side_pieces:882")
					continue
				LapSpy.lap("side_pieces:883")
				var h: float = data.decode_u16(offset + 12) / 100.0
				LapSpy.lap("side_pieces:884")
				var radius: float = minf(data.decode_u16(offset + 10) / 200.0, STANDING_WIDEST)
				LapSpy.lap("side_pieces:885")
				if h < STANDING_HEIGHT or radius < STANDING_RADIUS:
					LapSpy.lap("side_pieces:886")
					continue
				LapSpy.lap("side_pieces:887")
				var base: float = storey_y + data.decode_s16(offset + 6) / 100.0
				LapSpy.lap("side_pieces:888")
				if base > floor_y + STANDING_VERTICAL or base + h < floor_y - STANDING_VERTICAL + STANDING_HEIGHT:
					LapSpy.lap("side_pieces:889")
					continue
				LapSpy.lap("side_pieces:890")
				var edge_idx: int = data.decode_u32(offset + 17)
				LapSpy.lap("side_pieces:891")
				if edge_idx >= pieces.closed.size() or pieces.closed[edge_idx] != 1:
					LapSpy.lap("side_pieces:892")
					continue
				LapSpy.lap("side_pieces:893")
				var mesh_idx: int = data.decode_u16(offset + MESH_AT)
				LapSpy.lap("side_pieces:894")
				if mesh_idx >= pieces.meshes.size():
					LapSpy.lap("side_pieces:895")
					continue
				LapSpy.lap("side_pieces:896")
				var mesh_name: String = pieces.meshes[mesh_idx]
				LapSpy.lap("side_pieces:897")
				var edge_key: String = pieces.edges[edge_idx]
				LapSpy.lap("side_pieces:898")
				if pieces.inside_only.has(edge_key):
					LapSpy.lap("side_pieces:899")
					var covered: PackedStringArray = pieces.covered_rooms(catalogue, edge_key)
					LapSpy.lap("side_pieces:900")
					if not covered.is_empty() and not (id in covered):
						LapSpy.lap("side_pieces:901")
						continue
				LapSpy.lap("side_pieces:902")
				var local_x: float = (px - centre.x) / scale_x
				LapSpy.lap("side_pieces:903")
				var local_z: float = -(py - centre.y) / scale_y
				LapSpy.lap("side_pieces:904")
				var spots: PackedVector3Array = result.get(mesh_name, PackedVector3Array())
				LapSpy.lap("side_pieces:905")
				spots.append(Vector3(local_x, local_z, radius / scale_x))
				LapSpy.lap("side_pieces:906")
				result[mesh_name] = spots
	LapSpy.lap("side_pieces:907")
	return result

func posts_in(tile_key: Vector4i) -> PackedInt32Array:
	LapSpy.lap("side_pieces:910")
	if not _posts.has(tile_key):
		LapSpy.lap("side_pieces:911")
		var rows := PackedInt32Array()
		LapSpy.lap("side_pieces:912")
		var span := span_of_tile(tile_key)
		LapSpy.lap("side_pieces:913")
		var role := roles.find(POST)
		LapSpy.lap("side_pieces:914")
		for row: int in range(span.x, span.x + span.y):
			LapSpy.lap("side_pieces:915")
			if data[row * RECORD + 1] & ROLE_MASK == role:
				LapSpy.lap("side_pieces:916")
				rows.append(row)
		LapSpy.lap("side_pieces:917")
		_posts[tile_key] = rows
	LapSpy.lap("side_pieces:918")
	return _posts[tile_key]

func posts_near(tile_key: Vector4i, at: Vector3, reach: float) -> PackedInt32Array:
	LapSpy.lap("side_pieces:921")
	var found := PackedInt32Array()
	LapSpy.lap("side_pieces:922")
	var spot := Vector2(at.x, -at.z)
	LapSpy.lap("side_pieces:923")
	var low := Vector2i(((spot - Vector2.ONE * reach) / TILE).floor())
	LapSpy.lap("side_pieces:924")
	var high := Vector2i(((spot + Vector2.ONE * reach) / TILE).floor())
	LapSpy.lap("side_pieces:925")
	for x: int in range(low.x, high.x + 1):
		LapSpy.lap("side_pieces:926")
		for y: int in range(low.y, high.y + 1):
			LapSpy.lap("side_pieces:927")
			for row: int in posts_in(tile_key + Vector4i(0, 0, x, y)):
				LapSpy.lap("side_pieces:928")
				var within := Vector2(data.decode_u16(row * RECORD + 2), data.decode_u16(row * RECORD + 4)) / 65535.0
				LapSpy.lap("side_pieces:929")
				if ((Vector2(x, y) + within) * TILE).distance_to(spot) <= reach:
					LapSpy.lap("side_pieces:930")
					found.append(row)
	LapSpy.lap("side_pieces:931")
	return found

func edge_of_row(row: int) -> String:
	LapSpy.lap("side_pieces:934")
	return edges[data.decode_u32(row * RECORD + 17)]

func foot_of_row(row: int) -> float:
	LapSpy.lap("side_pieces:937")
	return data.decode_s16(row * RECORD + 6) / 100.0

func width_of_row(row: int) -> float:
	LapSpy.lap("side_pieces:940")
	return data.decode_u16(row * RECORD + 10) / 100.0

func top_of_row(row: int) -> float:
	LapSpy.lap("side_pieces:943")
	return (data.decode_s16(row * RECORD + 6) + data.decode_u16(row * RECORD + 12)) / 100.0

func side_rows(id: String, edge: int) -> PackedInt32Array:
	LapSpy.lap("side_pieces:946")
	var rows := PackedInt32Array()
	LapSpy.lap("side_pieces:947")
	for tile_key: Vector4i in tiles_of_room(id):
		LapSpy.lap("side_pieces:948")
		var span: Vector2i = span_of_tile(tile_key)
		LapSpy.lap("side_pieces:949")
		for row: int in range(span.x, span.x + span.y):
			LapSpy.lap("side_pieces:950")
			if data.decode_u32(row * RECORD + 17) == edge:
				LapSpy.lap("side_pieces:951")
				rows.append(row)
	LapSpy.lap("side_pieces:952")
	return rows

func place_of_row(id: String, row: int) -> Vector3:
	LapSpy.lap("side_pieces:955")
	for tile_key: Vector4i in tiles_of_room(id):
		LapSpy.lap("side_pieces:956")
		var span: Vector2i = span_of_tile(tile_key)
		LapSpy.lap("side_pieces:957")
		if row >= span.x and row < span.x + span.y:
			LapSpy.lap("side_pieces:958")
			return Vector3(tile_key.z * TILE + data.decode_u16(row * RECORD + 2) / 65535.0 * TILE, 0.0,
				-tile_key.w * TILE - data.decode_u16(row * RECORD + 4) / 65535.0 * TILE)
	LapSpy.lap("side_pieces:960")
	return Vector3.INF

func reaches(row: int, normal: Vector3) -> Vector2:
	LapSpy.lap("side_pieces:963")
	var offset: int = row * RECORD
	LapSpy.lap("side_pieces:964")
	if not roles[data[offset + 1] & ROLE_MASK] in ["kit_wall", "kit_lining", "kit_plain"]:
		LapSpy.lap("side_pieces:965")
		return Vector2(-1.0, -1.0)
	LapSpy.lap("side_pieces:966")
	var mesh_name: String = meshes[data.decode_u16(offset + MESH_AT)]
	LapSpy.lap("side_pieces:967")
	var facts: Variant = kit_meshes.get(mesh_name)
	LapSpy.lap("side_pieces:968")
	var base: Mesh = _kit_base_mesh(mesh_name, facts as Dictionary) if facts is Dictionary else null
	LapSpy.lap("side_pieces:969")
	if base == null:
		LapSpy.lap("side_pieces:970")
		return Vector2(-1.0, -1.0)
	LapSpy.lap("side_pieces:971")
	var box: AABB = base.get_aabb()
	LapSpy.lap("side_pieces:972")
	var scale_z: float = float((facts as Dictionary)["flat"]) if (facts as Dictionary).has("flat") else float((facts as Dictionary).get("depth", 1.0))
	LapSpy.lap("side_pieces:973")
	if scale_z <= 0.0:
		LapSpy.lap("side_pieces:974")
		scale_z = 1.0
	LapSpy.lap("side_pieces:975")
	var front: float = maxf(0.0, -box.position.z * scale_z)
	LapSpy.lap("side_pieces:976")
	var back: float = maxf(0.0, box.end.z * scale_z)
	LapSpy.lap("side_pieces:977")
	return Vector2(front, back) if aligned(row, normal) else Vector2(back, front)

func aligned(row: int, normal: Vector3) -> bool:
	LapSpy.lap("side_pieces:980")
	var yaw: float = data.decode_u16(row * RECORD + 8) / 65535.0 * TAU
	LapSpy.lap("side_pieces:981")
	return Vector3(sin(yaw), 0.0, cos(yaw)).dot(normal) >= 0.0

func wall_face_depths(ways: BakedEdges, id: String, side: int, normal: Vector3) -> Vector2:
	LapSpy.lap("side_pieces:984")
	var key: String = key_of(ways, id, side)
	LapSpy.lap("side_pieces:985")
	if key.is_empty() or not draws(key):
		LapSpy.lap("side_pieces:986")
		return Vector2(-1.0, -1.0)
	LapSpy.lap("side_pieces:987")
	var jamb := Vector2(-1.0, -1.0)
	LapSpy.lap("side_pieces:988")
	var wall := Vector2(-1.0, -1.0)
	LapSpy.lap("side_pieces:989")
	for row: int in side_rows(id, edge_index[key]):
		LapSpy.lap("side_pieces:990")
		var pair: Vector2 = reaches(row, normal)
		LapSpy.lap("side_pieces:991")
		if pair.x < 0.0:
			LapSpy.lap("side_pieces:992")
			continue
		LapSpy.lap("side_pieces:993")
		var facing: bool = aligned(row, normal)
		LapSpy.lap("side_pieces:994")
		var mesh_name: String = meshes[data.decode_u16(row * RECORD + MESH_AT)]
		LapSpy.lap("side_pieces:995")
		if "wall-half" in mesh_name or "wall_half" in mesh_name:
			LapSpy.lap("side_pieces:996")
			if facing or pair.x > 0.0:
				LapSpy.lap("side_pieces:997")
				jamb.x = maxf(jamb.x, pair.x)
			LapSpy.lap("side_pieces:998")
			if not facing or pair.y > 0.0:
				LapSpy.lap("side_pieces:999")
				jamb.y = maxf(jamb.y, pair.y)
		else:
			LapSpy.lap("side_pieces:1001")
			if facing or pair.x > 0.0:
				LapSpy.lap("side_pieces:1002")
				wall.x = maxf(wall.x, pair.x)
			LapSpy.lap("side_pieces:1003")
			if not facing or pair.y > 0.0:
				LapSpy.lap("side_pieces:1004")
				wall.y = maxf(wall.y, pair.y)
	LapSpy.lap("side_pieces:1005")
	if jamb.x >= 0.0 or jamb.y >= 0.0 or wall.x >= 0.0 or wall.y >= 0.0:
		LapSpy.lap("side_pieces:1006")
		return Vector2(jamb.x if jamb.x >= 0.0 else maxf(wall.x, 0.0), jamb.y if jamb.y >= 0.0 else maxf(wall.y, 0.0))
	LapSpy.lap("side_pieces:1007")
	return Vector2(-1.0, -1.0)

static func window_share(mesh_name: String) -> float:
	LapSpy.lap("side_pieces:1010")
	var file: String = mesh_name.trim_suffix(":m").trim_suffix(":lining").trim_prefix("kit:")
	LapSpy.lap("side_pieces:1011")
	for own: String in WallKits.windows():
		LapSpy.lap("side_pieces:1012")
		if WallKits.kit_file(own) == file:
			LapSpy.lap("side_pieces:1013")
			return float(WallKits.windows()[own])
	LapSpy.lap("side_pieces:1014")
	return 0.0

func wall_parts(ways: BakedEdges, layout: MapLayout, id: String, side: int) -> Array[Dictionary]:
	LapSpy.lap("side_pieces:1017")
	var parts: Array[Dictionary] = []
	LapSpy.lap("side_pieces:1018")
	var rect: Rect2 = layout.rect_of(id)
	LapSpy.lap("side_pieces:1019")
	var cells: Vector2 = Vector2(rect.size.y, rect.size.x) if side % 2 == 0 else rect.size
	LapSpy.lap("side_pieces:1020")
	var normal: Vector3 = RectIndex.side_normal(side)
	LapSpy.lap("side_pieces:1021")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy.lap("side_pieces:1022")
	var centre := Vector3(rect.get_center().x, 0.0, -rect.get_center().y) * Grid.SIZE
	LapSpy.lap("side_pieces:1023")
	var deep: float = MapLayout.room_scale(layout, id) / cells.y
	LapSpy.lap("side_pieces:1024")
	for key: String in keys_along(ways, layout, id, side):
		LapSpy.lap("side_pieces:1025")
		if key.is_empty() or not draws(key):
			LapSpy.lap("side_pieces:1026")
			continue
		LapSpy.lap("side_pieces:1027")
		var found: Array[Dictionary] = []
		LapSpy.lap("side_pieces:1028")
		var holes: Array[Dictionary] = []
		LapSpy.lap("side_pieces:1029")
		var plain: float = INF
		LapSpy.lap("side_pieces:1030")
		for row: int in side_rows(id, edge_index[key]):
			LapSpy.lap("side_pieces:1031")
			var reach: float = reaches(row, normal).x
			LapSpy.lap("side_pieces:1032")
			if reach <= PIER_REACH:
				LapSpy.lap("side_pieces:1033")
				continue
			LapSpy.lap("side_pieces:1034")
			var offset: int = row * RECORD
			LapSpy.lap("side_pieces:1035")
			var along: float = (place_of_row(id, row) - centre).dot(tangent)
			LapSpy.lap("side_pieces:1036")
			var half: float = data.decode_u16(offset + 10) / 200.0
			LapSpy.lap("side_pieces:1037")
			var mesh_name: String = meshes[data.decode_u16(offset + MESH_AT)]
			LapSpy.lap("side_pieces:1038")
			plain = minf(plain, reach)
			LapSpy.lap("side_pieces:1039")
			found.append({"from": (along - half) / cells.x, "to": (along + half) / cells.x,
				"face": Grid.SIZE * 0.5 - reach * deep, "kind": "wall", "reach": reach,
				"rough": WallKits.bare_rock(mesh_name.trim_prefix("kit:").get_slice(":", 0))})
			LapSpy.lap("side_pieces:1042")
			var share: float = window_share(mesh_name)
			LapSpy.lap("side_pieces:1043")
			if share > 0.0:
				LapSpy.lap("side_pieces:1044")
				var hole: float = share * half * 2.0 / float((kit_meshes[mesh_name] as Dictionary)["width"])
				LapSpy.lap("side_pieces:1045")
				holes.append({"from": (along - hole) / cells.x, "to": (along + hole) / cells.x, "face": Grid.SIZE * 0.5 - reach * deep, "kind": "window"})
		LapSpy.lap("side_pieces:1046")
		for part: Dictionary in found:
			LapSpy.lap("side_pieces:1047")
			if part["kind"] == "wall" and float(part["reach"]) > plain + PIER_REACH:
				LapSpy.lap("side_pieces:1048")
				part["kind"] = "pier"
		LapSpy.lap("side_pieces:1049")
		parts.append_array(found)
		LapSpy.lap("side_pieces:1050")
		parts.append_array(holes)
	LapSpy.lap("side_pieces:1051")
	return parts

const PIER_REACH: float = 0.1

static func _kit_base_mesh(mesh_name: String, facts: Dictionary) -> Mesh:
	LapSpy.lap("side_pieces:1056")
	if facts.has("look"):
		LapSpy.lap("side_pieces:1057")
		return WallPieces.mesh(str(facts.get("piece", "")), str(facts["look"]))
	LapSpy.lap("side_pieces:1058")
	return CaveKit.loaded(CaveKit.DRAWN_KEY + mesh_name.trim_suffix(":m").get_slice(":", 1), str(facts.get("path", "")))

static func window_spot(catalogue: MapCatalogue, id: String, side: int) -> Vector3:
	LapSpy.lap("side_pieces:1061")
	if not WayRecords.ours(catalogue):
		LapSpy.lap("side_pieces:1062")
		return Vector3.INF
	LapSpy.lap("side_pieces:1063")
	var rows: Dictionary = WayRecords.sides(catalogue)
	LapSpy.lap("side_pieces:1064")
	for pair: Array in WayRecords.sides_of(catalogue, id):
		LapSpy.lap("side_pieces:1065")
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str(pair[0])), "faces"), str(pair[1]))
		LapSpy.lap("side_pieces:1066")
		var window: Dictionary = TypedRead.dict(face, "window")
		LapSpy.lap("side_pieces:1067")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not window.has("at") or not TypedRead.flag(face, "exit") or TypedRead.flag(face, "secret") \
				or WayRecords.unseen(face):
			LapSpy.lap("side_pieces:1069")
			continue
		LapSpy.lap("side_pieces:1070")
		var at: Array = window["at"]
		LapSpy.lap("side_pieces:1071")
		return Vector3(float(at[0]), 0.0, -float(at[1]))
	LapSpy.lap("side_pieces:1072")
	return Vector3.INF

static func opened_door(catalogue: MapCatalogue, id: String, side: int) -> Vector3:
	LapSpy.lap("side_pieces:1075")
	var layout: MapLayout = catalogue.layout
	LapSpy.lap("side_pieces:1076")
	var door: Vector3 = RectIndex.door_local(layout, id, side)
	LapSpy.lap("side_pieces:1077")
	if not WayRecords.ours(catalogue):
		LapSpy.lap("side_pieces:1078")
		return door
	LapSpy.lap("side_pieces:1079")
	var rows: Dictionary = WayRecords.sides(catalogue)
	LapSpy.lap("side_pieces:1080")
	for pair: Array in WayRecords.sides_of(catalogue, id):
		LapSpy.lap("side_pieces:1081")
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str(pair[0])), "faces"), str(pair[1]))
		LapSpy.lap("side_pieces:1082")
		var window: Dictionary = TypedRead.dict(face, "window")
		LapSpy.lap("side_pieces:1083")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not window.has("at") or not TypedRead.flag(face, "exit") or TypedRead.flag(face, "secret"):
			LapSpy.lap("side_pieces:1084")
			continue
		LapSpy.lap("side_pieces:1085")
		var ways: BakedEdges = BakedEdges.of(catalogue)
		LapSpy.lap("side_pieces:1086")
		var centre: float = MapRoomView.opening_centre(layout, SidePieces.of(ways), ways, id, id, side, window)
		LapSpy.lap("side_pieces:1087")
		var size: Vector2 = layout.rect_of(id).size
		LapSpy.lap("side_pieces:1088")
		var axis: int = 0 if side % 2 == 1 else 2
		LapSpy.lap("side_pieces:1089")
		var length: float = size.x if axis == 0 else size.y
		LapSpy.lap("side_pieces:1090")
		door[axis] = centre / length
		LapSpy.lap("side_pieces:1091")
		var gate: Vector3 = gem_gate(layout, id, side)
		LapSpy.lap("side_pieces:1092")
		if gate.is_finite() and not is_zero_approx(centre) and str(TypedRead.dict(rows, str(pair[0])).get("drawer", "")).begins_with("model:"):
			LapSpy.lap("side_pieces:1093")
			var reach: float = maxf(0.0, length * Grid.SIZE - float(window.get("width", 0.0))) * 0.5
			LapSpy.lap("side_pieces:1094")
			door[axis] = clampf(gate[axis] * length, -reach, reach) / length
		LapSpy.lap("side_pieces:1095")
		break
	LapSpy.lap("side_pieces:1096")
	return door

static func gem_gate(layout: MapLayout, id: String, side: int) -> Vector3:
	LapSpy.lap("side_pieces:1099")
	if layout.ground == null or layout.ground.land.surface == null:
		LapSpy.lap("side_pieces:1100")
		return Vector3.INF
	LapSpy.lap("side_pieces:1101")
	for approach: Dictionary in TypedRead.arr(layout.ground.land.surface.socket_of(id), "approaches"):
		LapSpy.lap("side_pieces:1102")
		var out: Array = approach.get("out", [0.0, 0.0])
		LapSpy.lap("side_pieces:1103")
		if str(approach.get("room", "")) != id or TypedRead.flag(approach, "climb") or Vector2(float(out[0]), float(out[1])) != INWARD[side]:
			LapSpy.lap("side_pieces:1104")
			continue
		LapSpy.lap("side_pieces:1105")
		var at: Array = approach["at"]
		LapSpy.lap("side_pieces:1106")
		var cell: Vector3i = layout.cell_of(id)
		LapSpy.lap("side_pieces:1107")
		var own := Transform3D(RectIndex.size_basis(layout, id), RectIndex.size_offset(layout, id))
		LapSpy.lap("side_pieces:1108")
		return own.affine_inverse() * Vector3((float(at[0]) - cell.x) * Grid.SIZE, 0.0, -(float(at[1]) - cell.y) * Grid.SIZE)
	LapSpy.lap("side_pieces:1109")
	return Vector3.INF
