class_name SidePieces
extends RefCounted

const FILE: String = BakeFolder.SIDE_PIECES
const RECORD: int = 21
const CLOSES_BIT: int = 0x80
const ROLE_MASK: int = 0x7f
const TILE: float = 64.0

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
const COURSE_ROLES: PackedStringArray = ["core", "hero", "cover", "small", "filler", "kit_wall", "kit_seam", "kit_post", "kit_plain"]
const KIT_ROLES: PackedStringArray = ["kit_wall", "kit_seam", "kit_post"]
var _shells: TileStore = null
var kit_edges: PackedByteArray = PackedByteArray()
var plain_edges: PackedByteArray = PackedByteArray()
var kit_pieces: Dictionary[int, PackedInt32Array] = {}
var kit_storeys: Dictionary[int, PackedInt32Array] = {}
const STANDS_FROM: float = 0.1
var kit_meshes: Dictionary = {}
var kit_looks: Array = []
var room_a: PackedStringArray = []
var room_b: PackedStringArray = []
var _lit: PackedByteArray = PackedByteArray()
var entrances: Dictionary = {}
var tower_ways: Dictionary = {}
var inside_only: Dictionary = {}
var together: Dictionary[String, PackedStringArray] = {}
var tiles: Dictionary[Vector2i, Vector2i] = {}
var frame_tiles: Dictionary[Vector4i, Vector2i] = {}
var _room_tiles: Dictionary[String, Dictionary] = {}
var frames: PackedStringArray = [""]
var count: int = 0
var data: PackedByteArray = PackedByteArray()
var reason: String = ""
var load_ms: int = 0

static func of(ways: BakedEdges, on_layout: MapLayout = null) -> SidePieces:
	if ways == null or ways.bake_pieces != null:
		return ways.bake_pieces as SidePieces if ways != null else null
	var made := SidePieces.new()
	if not made.read(BakeFolder.in_map(ways.catalogue_of(), FILE)):
		return null
	var catalogue: MapCatalogue = ways.catalogue_of()
	var laid: MapLayout = on_layout if on_layout != null else (catalogue.layout if catalogue != null else null)
	for key: String in made.edges:
		if pseudo(key):
			continue
		var first: String = key.get_slice("|", 0)
		var kind: String = ways.kind_of(first.get_slice(":", 0), first.get_slice(":", 1))
		if kind.is_empty() or not (kind in DRAWN_KINDS or made.kit_edges[made.edge_index[key]] == 1 or made.entrances.has(key)):
			made.exclude(key)
		elif catalogue != null and not kind in [EdgeWay.OPENING, EdgeWay.DRAWN] and not made.interface_edges.has(key) \
				and made.closed[made.edge_index[key]] != 1 \
				and (off_land(catalogue, made.room_a[made.edge_index[key]], laid) or off_land(catalogue, made.room_b[made.edge_index[key]], laid)):
			made.exclude(key)
		elif (kind in [EdgeWay.OPENING, EdgeWay.DRAWN] or made.joined[made.edge_index[key]] == 1) and catalogue != null \
				and not framed_here(catalogue, key, laid) and made.kit_edges[made.edge_index[key]] != 1:
			made.exclude(key)
	ways.bake_pieces = made
	return made

static func off_land(catalogue: MapCatalogue, id: String, layout: MapLayout = null) -> bool:
	return not id.is_empty() and catalogue.rooms.has(id) and place_of(catalogue, id, layout) == "local"

const DRAWN_KINDS: PackedStringArray = [EdgeWay.CLOSED, EdgeWay.VOID, EdgeWay.OPENING, EdgeWay.DRAWN]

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

static func is_lip(key: String) -> bool:
	return key.begins_with("lip:")

const WAY_PSEUDO: PackedStringArray = ["steps:"]

static func pseudo(key: String) -> bool:
	return is_lip(key) or is_ring(key) or is_rest(key) or way_key(key) != key

static func is_rest(key: String) -> bool:
	return key.begins_with("rest:")

static func is_ring(key: String) -> bool:
	return key.begins_with("ring:")

static func way_key(key: String) -> String:
	for prefix: String in WAY_PSEUDO:
		if key.begins_with(prefix):
			return key.substr(prefix.length())
	return key

static func rooms_of(key: String) -> PackedStringArray:
	if is_lip(key) or is_ring(key) or is_rest(key):
		return PackedStringArray([key.get_slice("#", 0).get_slice("/", key.get_slice("#", 0).count("/")), ""])
	var halves: PackedStringArray = way_key(key).split("|")
	return PackedStringArray([halves[0].get_slice(":", 0), halves[1].get_slice(":", 0) if halves.size() > 1 else ""])

static func drawn_in(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	return pieces != null and pieces.drawn_side(ways, id, side)

static func in_interface(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	if pieces == null or side < 0 or side >= Grid.SIDES.size():
		return false
	var edge: EdgeWay = ways.record(id, Grid.SIDES[side])
	return edge != null and pieces.interface_edges.has(edge.key)

var room_drawn := PackedStringArray()

const DRAWERS: PackedStringArray = ["shell", "bake", "interface", "open", "way_in", "sea_cliff", "opening", "door", "aloft", "no_record", "no_bake"]

static func drawer_of(catalogue: MapCatalogue, id: String, side: int) -> String:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	if pieces == null or side < 0 or side >= Grid.SIDES.size():
		return "no_bake"
	var key: String = pieces.key_of(ways, id, side)
	var listed: bool = pieces.edge_index.has(key)
	if listed and pieces.shell_edge(TileStore.of(catalogue), pieces.edge_index[key], str(catalogue.layout.frame_of(id))):
		return "shell"
	if listed and pieces.interface_edges.has(key):
		return "interface"
	if listed and str(pieces.held.get(key, "")) in pieces.room_drawn:
		return str(pieces.held[key])
	if listed and pieces.draws(key):
		return "bake"
	var edge: EdgeWay = ways.record(id, Grid.SIDES[side])
	if edge != null and edge.kind == EdgeWay.OPEN:
		return "open"
	if edge != null and edge.kind == EdgeWay.DRAWN:
		return "way_in"
	if BakedRooms.flag(catalogue, id, "aloft"):
		return "aloft"
	var way: Dictionary = KnownExits.closure_on(catalogue, id, side)
	var opening: bool = bool(way.get("opening", false)) or MapRoomView.listed_openings.has(id + ":" + str(side))
	for other: String in catalogue.layout.beside(id, side):
		opening = opening or ElevationRead.eased_between(catalogue.layout, id, other)
	if bool(way.get("door", false)):
		return "door"
	if opening:
		return "opening"
	if not listed:
		return "no_record"
	return "opening"

static func missing(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	if catalogue == null or overlay == null or side < 0 or side >= Grid.SIDES.size() or not catalogue.exits_of(id).has(Grid.SIDES[side]):
		return false
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	return pieces != null and not pieces.edge_index.has(pieces.key_of(ways, id, side)) and drawer_of(catalogue, id, side) == "no_record"

static func taken_off_with(catalogue: MapCatalogue, rooms: Array[String]) -> PackedStringArray:
	var found := PackedStringArray()
	if catalogue == null:
		return found
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	if pieces == null:
		return found
	for room: String in rooms:
		if not pieces.together.has(room):
			continue
		var joined: PackedStringArray = pieces.together[room]
		for other: String in joined:
			if not other in rooms and not other in found:
				found.append(other)
	return found

static func place_of(catalogue: MapCatalogue, id: String, on_layout: MapLayout = null) -> String:
	var layout: MapLayout = on_layout if on_layout != null else catalogue.layout
	if layout.frame_of(id) != MapLayout.WORLD:
		return "local"
	return "small" if layout.scale_of(id) < 1.0 - MapLayout.RECT_EPSILON else "land"

func key_of(ways: BakedEdges, id: String, side: int) -> String:
	if side < 0 or side >= Grid.SIDES.size():
		return ""
	var own: String = "%s:%s|" % [id, Grid.SIDES[side]]
	if edge_index.has(own):
		return own
	var edge: EdgeWay = ways.record(id, Grid.SIDES[side])
	return edge.key if edge != null else ""

func use_shells(file: TileStore) -> void:
	_shells = file

func shells() -> TileStore:
	return _shells if _shells != null else TileStore.new()

func shell_wall(at: int) -> bool:
	if not roles[data[at * RECORD + 1] & ROLE_MASK] in KIT_ROLES or _shells == null or _shells.owned.is_empty():
		return false
	var edge: int = data.decode_u32(at * RECORD + 17)
	return (room_a[edge].is_empty() or _shells.owns(room_a[edge])) and (room_b[edge].is_empty() or _shells.owns(room_b[edge]))

func shell_gap(edge: int, frame: int = -1) -> bool:
	return shell_edge(_shells, edge, frames[frame] if frame >= 0 and frame < frames.size() else "")

func shell_edge(shells: TileStore, edge: int, frame: String) -> bool:
	if shells == null or shells.owned.is_empty():
		return false
	if not room_a[edge].is_empty() and not room_b[edge].is_empty() and shells.owns(room_a[edge]) and shells.owns(room_b[edge]):
		return true
	if frame.is_empty():
		return false
	var own: String = edges[edge].get_slice(":", 0)
	return frame in [str(shells.frame_of.get(room_a[edge], "")), str(shells.frame_of.get(room_b[edge], "")), str(shells.frame_of.get(own, ""))]

static func shell_drawn(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	if pieces == null or side < 0 or side >= Grid.SIDES.size():
		return false
	var key: String = pieces.key_of(ways, id, side)
	return pieces.edge_index.has(key) and pieces.shell_edge(TileStore.of(catalogue), pieces.edge_index[key], str(catalogue.layout.frame_of(id)))

func drawn_side(ways: BakedEdges, id: String, side: int) -> bool:
	var key: String = key_of(ways, id, side)
	return not key.is_empty() and draws(key)

func kit_drawn(ways: BakedEdges, id: String, side: int) -> bool:
	var key: String = key_of(ways, id, side)
	return not key.is_empty() and draws(key) and kit_edges[edge_index[key]] == 1

func wall_drawn(ways: BakedEdges, id: String, side: int) -> bool:
	var key: String = key_of(ways, id, side)
	return not key.is_empty() and draws(key) and (kit_edges[edge_index[key]] == 1 or plain_edges[edge_index[key]] == 1)

func wall_top(ways: BakedEdges, id: String, side: int) -> float:
	if not wall_drawn(ways, id, side):
		return 0.0
	var layout: MapLayout = ways.catalogue_of().layout
	var floor: float = SpaceRead.floor_in_frame(layout, id, layout.frame_of(id))
	var edge: int = edge_index[key_of(ways, id, side)]
	var on_edge: PackedInt32Array = kit_pieces.get(edge, PackedInt32Array())
	var storeys: PackedInt32Array = kit_storeys.get(edge, PackedInt32Array())
	var top: float = 0.0
	for k: int in range(on_edge.size()):
		var at: int = on_edge[k]
		var base: float = storeys[k] * Grid.LEVEL_HEIGHT + data.decode_s16(at * RECORD + 6) / 100.0
		if base <= floor + STANDS_FROM:
			top = maxf(top, base + data.decode_u16(at * RECORD + 12) / 100.0 - floor)
	return top

func kit_way(ways: BakedEdges, id: String, side: int) -> String:
	var key: String = key_of(ways, id, side)
	if key.is_empty() or not draws(key) or kit_edges[edge_index[key]] == 0:
		return ""
	var row: Array = entrances.get(key, [])
	var name: String = str(row[3]) if row.size() > 3 else ""
	return name.trim_prefix("kit:") if not name.is_empty() else "-"

func read(path: String) -> bool:
	var began: int = Time.get_ticks_msec()
	loaded = false
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if packed.size() < 9:
		reason = "cannot read " + path
		return false
	var raw: PackedByteArray
	match char(packed[0]):
		"Z":
			var frame: PackedByteArray = packed.slice(1)
			var size: int = FrameLandFile.zstd_size(frame)
			if size <= 0:
				reason = path + ": the zstd frame does not say its size"
				return false
			raw = frame.decompress(size, FileAccess.COMPRESSION_ZSTD)
		"D": raw = packed.slice(1).decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE)
		_:
			reason = path + ": unknown codec " + char(packed[0])
			return false
	return from_raw(raw, began)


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
	interface = PackedStringArray(header.get("interface", []))
	interface_edges.clear()
	for key: String in interface:
		interface_edges[key] = true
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
	for name: String in kit_meshes:
		var row: Dictionary = kit_meshes[name]
		if bool(row.get("box", false)) and not row.has("look") and name.begins_with("kit:look/") and name.get_slice_count("/") == 3:
			row["look"] = name.get_slice("/", 1)
			row["piece"] = name.get_slice("/", 2).trim_suffix(":box")
			row["path"] = ""
	kit_looks = kits.get("looks", []) as Array if kits.get("looks", []) is Array else []
	held = header.get("held", {}) as Dictionary if header.get("held", {}) is Dictionary else {}
	inside_only = header.get("inside_only", {}) as Dictionary if header.get("inside_only", {}) is Dictionary else {}
	together.clear()
	for key: Variant in inside_only:
		var listed: Array = inside_only[key] as Array if inside_only[key] is Array else []
		for room: Variant in listed:
			var joined: PackedStringArray = together[str(room)] if together.has(str(room)) else PackedStringArray()
			for other: Variant in listed:
				if not str(other) in joined:
					joined.append(str(other))
			together[str(room)] = joined
	over_wall = header.get("over_wall", {}) as Dictionary if header.get("over_wall", {}) is Dictionary else {}
	room_drawn = PackedStringArray()
	for reason: Variant in (header.get("room_drawn", []) as Array if header.get("room_drawn", []) is Array else []):
		room_drawn.append(str(reason))
	var shown_elsewhere := PackedStringArray()
	for key: Variant in held:
		if not str(held[key]) in room_drawn:
			shown_elsewhere.append(str(key))
	_mark_closed(land_edges + interface + shown_elsewhere)
	index_rooms()
	loaded = true
	reason = ""
	load_ms = Time.get_ticks_msec() - began
	return true

func tiles_of_room(room: String) -> Dictionary:
	return _room_tiles.get(room, {})

func index_rooms() -> void:
	_room_tiles.clear()
	for tile: Vector2i in tiles:
		_index_span(Vector4i(0, 0, tile.x, tile.y), tiles[tile])
	for key: Vector4i in frame_tiles:
		_index_span(key, frame_tiles[key])

func _index_span(key: Vector4i, span: Vector2i) -> void:
	var seen: Dictionary[int, bool] = {}
	for at: int in range(span.x, span.x + span.y):
		seen[data.decode_u32(at * RECORD + 17)] = true
	for edge: int in seen:
		_add_room_tile(room_a[edge], key)
		_add_room_tile(room_b[edge], key)

func _add_room_tile(room: String, key: Vector4i) -> void:
	if room.is_empty():
		return
	if not _room_tiles.has(room):
		_room_tiles[room] = {}
	(_room_tiles[room] as Dictionary)[key] = true

func _mark_closed(empty: PackedStringArray) -> void:
	closed.resize(edges.size())
	closed.fill(0)
	joined.resize(edges.size())
	joined.fill(0)
	kit_edges.resize(edges.size())
	kit_edges.fill(0)
	plain_edges.resize(edges.size())
	plain_edges.fill(0)
	kit_pieces.clear()
	kit_storeys.clear()
	var starts := PackedInt32Array()
	var storey_of_start: Dictionary[int, int] = {}
	for key: Vector4i in frame_tiles:
		if frame_tiles[key].y > 0:
			starts.append(frame_tiles[key].x)
			storey_of_start[frame_tiles[key].x] = key.y
	for tile: Vector2i in tiles:
		if tiles[tile].y > 0:
			starts.append(tiles[tile].x)
			storey_of_start[tiles[tile].x] = 0
	starts.sort()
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
			var on_edge: PackedInt32Array = kit_pieces.get(edge, PackedInt32Array())
			on_edge.append(at)
			kit_pieces[edge] = on_edge
			var storeys: PackedInt32Array = kit_storeys.get(edge, PackedInt32Array())
			var tile_start: int = starts.bsearch(at, false) - 1
			storeys.append(storey_of_start[starts[tile_start]] if tile_start >= 0 else 0)
			kit_storeys[edge] = storeys
	for key: String in empty:
		if edge_index.has(key):
			closed[edge_index[key]] = 1

func lit(edge: int, map: MapCatalogue) -> bool:
	if map == null:
		return true
	var known: int = _lit[edge]
	if known == 0:
		known = 1 if map.drawn(room_a[edge]) or map.drawn(room_b[edge]) else 2
		_lit[edge] = known
	return known == 1

func drawn_with(edge: int, map: MapCatalogue, body: String) -> bool:
	if map == null or body.is_empty() or map.layout.lifted.subs.is_empty():
		return true
	return StoreyRead.drawn_with(map.layout, room_a[edge], body) \
		or (not room_b[edge].is_empty() and StoreyRead.drawn_with(map.layout, room_b[edge], body))

func forget_lit() -> void:
	_lit.fill(0)

func exclude(key: String) -> void:
	var at: int = edge_index.get(key, -1)
	if at >= 0:
		closed[at] = 0

func draws(key: String) -> bool:
	var at: int = edge_index.get(key, -1)
	return loaded and at >= 0 and closed[at] == 1

func piece(tile: Vector2i, at: int) -> Dictionary:
	var offset: int = at * RECORD
	return {
		"mesh": meshes[data[offset]], "role": roles[data[offset + 1] & ROLE_MASK], "closes": data[offset + 1] & CLOSES_BIT != 0,
		"x": tile.x * TILE + data.decode_u16(offset + 2) / 65535.0 * TILE,
		"y": tile.y * TILE + data.decode_u16(offset + 4) / 65535.0 * TILE,
		"z": data.decode_s16(offset + 6) / 100.0, "yaw": data.decode_u16(offset + 8) / 65535.0 * TAU,
		"w": data.decode_u16(offset + 10) / 100.0, "h": data.decode_u16(offset + 12) / 100.0,
		"colour": Color8(data[offset + 14], data[offset + 15], data[offset + 16]), "edge": edges[data.decode_u32(offset + 17)]}

func entrance_of(ways: BakedEdges, id: String, side: int) -> Vector2:
	var key: String = key_of(ways, id, side)
	if key.is_empty() or not draws(key) or not entrances.has(key):
		return Vector2(NAN, NAN)
	var row: Array = entrances[key]
	if str(row[2]) == "model":
		return Vector2(NAN, 0.0)
	var along: float = float(row[5]) if row.size() > 5 and room_b[edge_index[key]] == id else float(row[0])
	return Vector2(along * (-1.0 if side % 2 == 0 else 1.0), float(row[1]))

func under_tower(ways: BakedEdges, id: String, side: int) -> bool:
	var key: String = key_of(ways, id, side)
	return not key.is_empty() and tower_ways.has(key)
