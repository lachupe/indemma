class_name SidePieces
extends RefCounted

const FILE: String = BakeFolder.SIDE_PIECES
const RECORD: int = 22
const SCHEMA: int = 2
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
const CLOSED: int = 1
const JOINED: int = 2
const KIT: int = 4
const PLAIN: int = 8
var _shells: TileStore = null
var kit_edges: PackedByteArray = PackedByteArray()
var plain_edges: PackedByteArray = PackedByteArray()
var _role_flags: PackedByteArray = PackedByteArray()
var _walls: PackedInt32Array = PackedInt32Array()
var _layouts: Array = []
var _shapes: Array = []
const STANDS_FROM: float = 0.1
var kit_meshes: Dictionary = {}
var kit_looks: Array = []
var room_a: PackedStringArray = []
var room_b: PackedStringArray = []
var _lit: PackedByteArray = PackedByteArray()
var entrances: Dictionary = {}
var tower_ways: Dictionary = {}
var arches: Dictionary = {}
var inside_only: Dictionary = {}
var together: Dictionary[String, PackedStringArray] = {}
var tiles: Dictionary[Vector2i, Vector2i] = {}
var frame_tiles: Dictionary[Vector4i, Vector2i] = {}
var edge_ends: Dictionary[int, PackedInt32Array] = {}
var kit_data := PackedByteArray()
var kit_ranges: Dictionary[int, Vector2i] = {}
var bank_offsets: Dictionary[int, PackedInt32Array] = {}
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
	if (_role_flags[data[at * RECORD + 1] & ROLE_MASK] & KIT) == 0 or _shells == null or _shells.owned.is_empty():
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

func wall_layout(key: String) -> Array:
	if not draws(key):
		return []
	var index: int = _walls[edge_index[key]]
	return _layouts[index] if index >= 0 else []

func wall_spans(wall: Array) -> Array:
	return _shapes[int(wall[0])] if not wall.is_empty() else []

func wall_top(wall: Array, floor: float) -> float:
	var top: float = 0.0
	if not wall.is_empty():
		for level: Array in wall[1]:
			var base: float = int(level[0]) * Grid.LEVEL_HEIGHT + int(level[1]) / 100.0
			if base <= floor + STANDS_FROM:
				top = maxf(top, base + int(level[2]) / 100.0 - floor)
	return top

func wall_foot(wall: Array, floor: float) -> float:
	var foot: float = INF
	if not wall.is_empty():
		for level: Array in wall[1]:
			var base: float = int(level[0]) * Grid.LEVEL_HEIGHT + int(level[1]) / 100.0
			if base <= floor + STANDS_FROM:
				foot = minf(foot, base - floor)
	return foot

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
	loaded = false
	if began < 0:
		began = Time.get_ticks_msec()
	if raw.size() < 8 or raw.slice(0, 4).get_string_from_ascii() != "SIDP":
		reason = "not a side pieces file"
		return false
	var head_size: int = raw.decode_u32(4)
	var head: Variant = JSON.parse_string(raw.slice(8, 8 + head_size).get_string_from_utf8())
	if not head is Dictionary or int((head as Dictionary).get("schema", 0)) != SCHEMA:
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
	var end: int = 8 + head_size + count * RECORD
	data = raw.slice(8 + head_size, end)
	kit_ranges.clear()
	kit_data = raw.slice(end)
	if data.size() != count * RECORD:
		reason = "records are %d bytes, the header says %d pieces" % [data.size(), count]
		return false
	if not header.get("side_index") is Dictionary:
		reason = "missing side index, rebake side pieces"
		push_error("SidePieces: " + reason)
		return false
	frames = PackedStringArray(header.get("frames", [""]))
	if not _read_index(header["side_index"], header.get("tiles", [])):
		return false
	entrances = header.get("entrances", {}) as Dictionary if header.get("entrances", {}) is Dictionary else {}
	tower_ways.clear()
	for key: Variant in header.get("tower_ways", []):
		tower_ways[str(key)] = true
	arches.clear()
	for key: Variant in header.get("arches", []):
		arches[str(key)] = true
	interface = PackedStringArray(header.get("interface", []))
	interface_edges.clear()
	for key: String in interface:
		interface_edges[key] = true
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
	loaded = true
	reason = ""
	load_ms = Time.get_ticks_msec() - began
	return true

func _read_index(index: Dictionary, rows: Array) -> bool:
	for field: String in ["flags", "role_flags", "walls", "tile_edges", "layouts", "shapes"]:
		if not index.get(field, []) is Array:
			reason = "invalid side index " + field
			return false
	var flags := PackedByteArray(index.get("flags", []))
	_role_flags = PackedByteArray(index.get("role_flags", []))
	_walls = PackedInt32Array(index.get("walls", []))
	_layouts = index.get("layouts", [])
	_shapes = index.get("shapes", [])
	var tile_edges: Array = index.get("tile_edges", [])
	if _role_flags.size() != roles.size() or flags.size() != edges.size() or _walls.size() != edges.size() or tile_edges.size() != rows.size():
		reason = "side index does not match edges or tiles"
		return false
	for shape: Variant in _shapes:
		if not shape is Array or shape.is_empty():
			reason = "invalid wall spans"
			return false
		for span: Variant in shape:
			if not span is Dictionary or not span.has_all(["kind", "from", "to", "face", "top"]):
				reason = "invalid wall span"
				return false
	for wall: Variant in _layouts:
		if not wall is Array or wall.size() != 2 or int(wall[0]) < 0 or int(wall[0]) >= _shapes.size() or not wall[1] is Array:
			reason = "invalid wall layout"
			return false
		for level: Variant in wall[1]:
			if not level is Array or level.size() != 3:
				reason = "invalid wall height"
				return false
	closed.resize(edges.size())
	joined.resize(edges.size())
	kit_edges.resize(edges.size())
	plain_edges.resize(edges.size())
	edge_index.clear()
	room_a.resize(edges.size())
	room_b.resize(edges.size())
	_lit.resize(edges.size())
	_lit.fill(0)
	for i: int in range(edges.size()):
		closed[i] = int(bool(flags[i] & CLOSED))
		joined[i] = int(bool(flags[i] & JOINED))
		kit_edges[i] = int(bool(flags[i] & KIT))
		plain_edges[i] = int(bool(flags[i] & PLAIN))
		if _walls[i] < -1 or _walls[i] >= _layouts.size() or (_walls[i] >= 0) != bool(flags[i] & (KIT | PLAIN)):
			reason = "invalid wall index"
			return false
		edge_index[edges[i]] = i
		var rooms: PackedStringArray = rooms_of(edges[i])
		room_a[i] = rooms[0]
		room_b[i] = rooms[1]
	return _read_tiles(rows, tile_edges, index)

func read_batches(rows: Array) -> bool:
	if kit_data.is_empty():
		return true
	var base: int = 8 + rows.size() * 4
	if kit_data.size() < base or kit_data.decode_u32(0) != 0x3142544b or kit_data.decode_u32(4) != rows.size():
		return false
	var start: int = base
	for i: int in rows.size():
		var end: int = base + kit_data.decode_u32(8 + i * 4)
		if end < start or end > kit_data.size() or (end - start) % 4 != 0:
			return false
		if end > start:
			kit_ranges[int(rows[i][2])] = Vector2i(start, end)
		start = end
	return start == kit_data.size()

func _read_tiles(rows: Array, tile_edges: Array, index: Dictionary) -> bool:
	edge_ends.clear()
	bank_offsets.clear()
	var indexed: bool = index.has("tile_ends") or index.has("tile_banks")
	if indexed:
		for field: String in ["tile_ends", "tile_banks"]:
			if not index.get(field) is Array or index[field].size() != rows.size():
				reason = "invalid tile index " + field
				return false
	tiles.clear()
	frame_tiles.clear()
	_room_tiles.clear()
	var world_rows := PackedInt32Array()
	var frame_rows := PackedInt32Array()
	for i: int in range(rows.size()):
		if not rows[i] is Array or rows[i].size() < 4 or not tile_edges[i] is Array:
			reason = "invalid side tile"
			return false
		var tile: Array = rows[i]
		if tile.size() > 5 and (int(tile[4]) != 0 or int(tile[5]) != 0):
			frame_rows.append(i)
		else:
			world_rows.append(i)
	if not read_batches(rows):
		reason = "invalid kit batch offsets"
		return false
	for i: int in world_rows + frame_rows:
		var row: Array = rows[i]
		var key := Vector4i(int(row[4]) if row.size() > 5 else 0, int(row[5]) if row.size() > 5 else 0, int(row[0]), int(row[1]))
		var span := Vector2i(int(row[2]), int(row[3]))
		if indexed and not read_runs(span, tile_edges[i], index["tile_ends"][i], index["tile_banks"][i]):
			reason = "invalid side record ranges"
			return false
		if key.x != 0 or key.y != 0:
			frame_tiles[key] = span
		else:
			tiles[Vector2i(key.z, key.w)] = span
		for value: Variant in tile_edges[i]:
			var edge: int = int(value)
			if edge < 0 or edge >= edges.size():
				reason = "invalid tile edge"
				return false
			_add_room_tile(room_a[edge], key)
			_add_room_tile(room_b[edge], key)
	return true

func read_runs(span: Vector2i, members: Array, ends: Variant, banks: Variant) -> bool:
	if not ends is Array or not banks is Array or ends.size() != members.size():
		return false
	if span.x < 0 or span.y <= 0 or span.x + span.y > count:
		return false
	var stops := PackedInt32Array(ends)
	var offsets := PackedInt32Array(banks)
	var previous: int = 0
	for i: int in stops.size():
		if stops[i] <= previous or stops[i] > span.y or data.decode_u32((span.x + previous) * RECORD + 17) != int(members[i]):
			return false
		previous = stops[i]
	if previous != span.y:
		return false
	previous = -1
	for offset: int in offsets:
		if offset <= previous or offset >= span.y:
			return false
		previous = offset
	edge_ends[span.x] = stops
	bank_offsets[span.x] = offsets
	return true

func tiles_of_room(room: String) -> Dictionary:
	return _room_tiles.get(room, {})

func _add_room_tile(room: String, key: Vector4i) -> void:
	if room.is_empty():
		return
	if not _room_tiles.has(room):
		_room_tiles[room] = {}
	(_room_tiles[room] as Dictionary)[key] = true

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
		"colour": Color8(data[offset + 14], data[offset + 15], data[offset + 16]), "edge": edges[data.decode_u32(offset + 17)],
		"variant": data[offset + 21]}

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

func arch_stands(ways: BakedEdges, id: String, side: int) -> bool:
	var key: String = key_of(ways, id, side)
	return not key.is_empty() and arches.has(key)
