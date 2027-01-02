class_name SidePieces
extends RefCounted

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
const GLASS_META: StringName = &"side_kit_glass"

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
var _away_plans: Dictionary = {}
var _indoor: Dictionary[String, PackedStringArray] = {}
var entrances: Dictionary = {}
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
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return [path]
	return [path, FileAccess.get_modified_time(path), file.get_length()]

static func of(ways: BakedEdges, on_layout: MapLayout = null) -> SidePieces:
	if ways == null:
		return null
	var kept := ways.bake_pieces as SidePieces
	if kept != null and kept.refused_file.is_empty():
		return kept
	var path: String = MapBake.in_map(ways.catalogue_of(), FILE)
	var stamp: Array = _stamp_of(path)
	if kept != null and kept.refused_file == stamp:
		return null
	var made := SidePieces.new()
	if not made.read(path):
		made.refused_file = stamp
		ways.bake_pieces = made
		if stamp.size() > 1:
			push_error("SidePieces: " + made.reason)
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
	return not id.is_empty() and catalogue.room_table.has(id) and place_of(catalogue, id, layout) == "local"

const DRAWN_KINDS: PackedStringArray = [EdgeWay.CLOSED, EdgeWay.VOID, EdgeWay.OPENING, EdgeWay.DRAWN]

static func framed_here(catalogue: MapCatalogue, key: String, layout: MapLayout = null) -> bool:
	var laid: MapLayout = layout if layout != null else catalogue.layout
	var frames: Dictionary[StringName, bool] = {}
	for half: String in key.split("|"):
		var id: String = half.get_slice(":", 0)
		if id.is_empty():
			continue
		if not catalogue.room_table.has(id):
			return false
		frames[laid.frame_of(id)] = true
	return frames.size() <= 1

static func is_lip(key: String) -> bool:
	return key.begins_with("lip:")

const WAY_PSEUDO: PackedStringArray = ["steps:"]
const REST: String = "rest:"

static func pseudo(key: String) -> bool:
	return is_lip(key) or is_ring(key) or is_rest(key) or way_key(key) != key

static func is_rest(key: String) -> bool:
	return key.begins_with(REST)

static func is_lone_rest(key: String) -> bool:
	return is_rest(key) and not key.contains("|")

static func is_ring(key: String) -> bool:
	return key.begins_with("ring:")

static func way_key(key: String) -> String:
	for prefix: String in WAY_PSEUDO:
		if key.begins_with(prefix):
			return key.substr(prefix.length())
	return key

static func sides_of(key: String) -> Array[Array]:
	var found: Array[Array] = []
	if is_lone_rest(key):
		found.append([rooms_of(key)[0], Grid.SIDES.find(key.get_slice("/", 0).trim_prefix(REST))])
		return found
	for face: String in key.trim_prefix(REST).split("|", false):
		found.append([face.get_slice(":", 0), Grid.SIDES.find(face.get_slice(":", 1))])
	return found

static func row_facts(row: Array, meshes: Dictionary) -> Dictionary:
	return row[8] if row.size() > 8 else meshes.get(str(row[0]), {})

static func rooms_of(key: String) -> PackedStringArray:
	if is_lip(key) or is_ring(key) or is_lone_rest(key):
		return PackedStringArray([key.get_slice("#", 0).get_slice("/", key.get_slice("#", 0).count("/")), ""])
	var halves: PackedStringArray = way_key(key).trim_prefix(REST).split("|")
	return PackedStringArray([halves[0].get_slice(":", 0), halves[1].get_slice(":", 0) if halves.size() > 1 else ""])

static func drawn_in(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	return pieces != null and pieces.drawn_side(ways, id, side)

static func closed_arrival(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var edge: EdgeWay = ways.record_at(id, side) if ways != null and ways.loaded() else null
	if edge == null or not edge.one_way or not edge.far_of(id).is_empty():
		return false
	var pieces: SidePieces = SidePieces.of(ways)
	var key: String = "%s:%s|" % [id, Grid.SIDES[side]]
	return pieces != null and not pieces.entrances.has(key) and not pieces.wall_layout(key).is_empty()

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

func covered_rooms(catalogue: MapCatalogue, edge: String) -> PackedStringArray:
	if not inside_only.has(edge):
		return PackedStringArray()
	var listed: Array = inside_only[edge]
	var fronts := BuildingIndex.resolved(catalogue, "fronts")
	var rooms := PackedStringArray()
	for face: Array in sides_of(edge):
		var id := str(face[0])
		rooms.append(id)
		if id in listed and fronts.has(id):
			return PackedStringArray()
	return shared_viewers(catalogue, rooms, PackedStringArray(listed))

func inside_rooms(catalogue: MapCatalogue, edge: String) -> PackedStringArray:
	var covered := covered_rooms(catalogue, edge)
	if not covered.is_empty():
		return covered
	var rooms := PackedStringArray(sides_of(edge).map(func(face: Array) -> String: return str(face[0])))
	return shared_viewers(catalogue, rooms, HouseKitCrown.owned_in(rooms))

static func shared_viewers(catalogue: MapCatalogue, rooms: PackedStringArray, owners: PackedStringArray) -> PackedStringArray:
	if owners.is_empty() or rooms.size() != 2 or catalogue == null or catalogue.layout == null:
		return owners
	var other := 1 if rooms[0] in owners else 0
	if rooms[other] in owners or rooms[1 - other] not in owners:
		return owners
	var layout := catalogue.layout
	for id: String in rooms:
		if not layout.room_table.has(id) or not BakedRooms.flag(catalogue, id, "encloses"):
			return owners
	if layout.frame_of(rooms[0]) != layout.frame_of(rooms[1]) or layout.storey_of(rooms[0]) != layout.storey_of(rooms[1]):
		return owners
	var viewers := owners.duplicate()
	viewers.append(rooms[other])
	return viewers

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

func shell_wall_of(edge: int, role: int) -> bool:
	if role < 0 or (_role_flags[role] & KIT) == 0 or _shells == null or _shells.owned.is_empty():
		return false
	return (room_a[edge].is_empty() or _shells.owns(room_a[edge])) and (room_b[edge].is_empty() or _shells.owns(room_b[edge]))

func shell_gap(edge: int, frame: int) -> bool:
	return shell_edge(_shells, edge, frames[frame] if frame >= 0 and frame < frames.size() else "")

func rock_wall(shells: TileStore, edge: int) -> bool:
	if shells == null or shells.owned.is_empty():
		return false
	if edge < 0 or edge >= edges.size():
		push_error("SidePieces: edge %d asked for its rock wall, the table holds %d" % [edge, edges.size()])
		return false
	return _taken[edge] == TAKEN_ROCK_WALL

func cave_rock(shells: TileStore, edge: int) -> String:
	if not rock_wall(shells, edge):
		return ""
	return shells.rock_of.get(room_a[edge] if shells.owns(room_a[edge]) else room_b[edge], "")

func shell_edge(shells: TileStore, edge: int, frame: String) -> bool:
	if shells == null or shells.owned.is_empty() or frame.is_empty() or _taken[edge] != TAKEN_SHELL:
		return false
	return frame in [str(shells.frame_of.get(room_a[edge], "")), str(shells.frame_of.get(room_b[edge], ""))]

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

func stretch_of(layout: MapLayout, key: String, id: String) -> Vector2:
	if rests.has(key):
		var kept := TypedRead.arr(rests, key)
		return Vector2(TypedRead.num_of(kept[0]), TypedRead.num_of(kept[1]))
	var faces := sides_of(key)
	var first := str(faces[0][0])
	if faces.size() > 1 and (not layout.room_table.has(first) or layout.frame_of(first) != layout.frame_of(id) or layout.storey_of(first) != layout.storey_of(id)):
		faces.reverse()
	return RectIndex.edge_stretch(layout, str(faces[0][0]), int(faces[0][1]), str(faces[1][0]) if faces.size() > 1 else "")

func way_middle(layout: MapLayout, key: String, id: String, side: int) -> Vector3:
	return RectIndex.stretch_middle(layout.rect_of(id), side, stretch_of(layout, key, id))

func keys_along(ways: BakedEdges, layout: MapLayout, id: String, side: int) -> PackedStringArray:
	var own := key_of(ways, id, side)
	if own.is_empty() or stretch_of(layout, own, id) == RectIndex.side_span(layout.rect_of(id), side):
		return PackedStringArray([own])
	var keys := PackedStringArray([own])
	var face := "%s:%s" % [id, Grid.SIDES[side]]
	for other: String in layout.beside(id, side):
		var far := "%s:%s" % [other, Grid.SIDES[(side + 2) % 4]]
		for key: String in [face + "|" + far, far + "|" + face, REST + face + "|" + far, REST + far + "|" + face]:
			if edge_index.has(key) and not keys.has(key):
				keys.append(key)
	var i := 0
	while rests.has("%s%s/%s#%d" % [REST, Grid.SIDES[side], id, i]):
		keys.append("%s%s/%s#%d" % [REST, Grid.SIDES[side], id, i])
		i += 1
	return keys

func room_spans(layout: MapLayout, key: String, id: String, side: int, spans: Array) -> Array:
	return placed_spans(spans, stretch_of(layout, key, id), layout.rect_of(id), side)

static func placed_spans(spans: Array, stretch: Vector2, rect: Rect2, side: int) -> Array:
	if spans.is_empty():
		return spans
	var half := Grid.SIZE * 0.5
	var whole := RectIndex.side_span(rect, side)
	var length := whole.y - whole.x
	var low := half * (2.0 * (stretch.x - whole.x) / length - 1.0)
	var high := half * (2.0 * (stretch.y - whole.x) / length - 1.0)
	var start := low if side < 2 else -high
	var end := high if side < 2 else -low
	var from := float(spans[0]["from"])
	var to := float(spans[-1]["to"])
	var units := (stretch.y - stretch.x) * Grid.SIZE / (to - from)
	var deep := units / (rect.size.x if side % 2 == 0 else rect.size.y)
	if is_equal_approx(start, from) and is_equal_approx(end, to) and is_equal_approx(deep, 1.0):
		return spans
	var placed := spans.duplicate(true)
	for span: Dictionary in placed:
		for bound: String in ["from", "to"]:
			var share := (float(span[bound]) - from) / (to - from)
			span[bound] = start * (1.0 - share) + end * share
		span["face"] = half - (half - float(span["face"])) * deep
	return placed

func wall_top(wall: Array, floor: float) -> float:
	var top: float = 0.0
	if not wall.is_empty():
		for level: Array in wall[1]:
			var base: float = int(level[0]) * Grid.LEVEL_HEIGHT + int(level[1]) / 100.0
			if base <= floor + STANDS_FROM:
				top = maxf(top, base + int(level[2]) / 100.0 - floor)
	return top

func own_wall_top(id: String, key: String, floor: float) -> float:
	var top: float = 0.0
	if not draws(key):
		return top
	var edge: int = edge_index[key]
	var post: int = roles.find(POST)
	for tile_key: Vector4i in tiles_of_room(id):
		var span := span_of_tile(tile_key)
		for row: int in range(first_row(span, edge), span.x + span.y):
			if data.decode_u32(row * RECORD + 17) != edge:
				break
			var role: int = data[row * RECORD + 1] & ROLE_MASK
			var base: float = tile_key.y * Grid.LEVEL_HEIGHT + foot_of_row(row)
			if role != post and _role_flags[role] & (KIT | PLAIN) and base <= floor + STANDS_FROM:
				top = maxf(top, tile_key.y * Grid.LEVEL_HEIGHT + top_of_row(row) - floor)
	return top

func own_wall_runs(layout: MapLayout, id: String, key: String, floor: float, covered: bool = false) -> Array:
	var stood: Array[Array] = []
	if not draws(key):
		return stood
	var edge: int = edge_index[key]
	var post: int = roles.find(POST)
	var door: int = roles.find("kit_door")
	var doorways: Array[Vector2] = []
	var side: int = -1
	for face: Array in sides_of(key):
		if str(face[0]) == id:
			side = int(face[1])
	if side < 0:
		return stood
	var normal := RectIndex.side_normal(side)
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var room := RectIndex.room_transform(layout, id, layout.frame_of(id), Vector3i(0, 0, layout.cell_of(id).z))
	var into := room.affine_inverse()
	var stretched: float = (room.basis * tangent).length()
	var rows: Array[Vector4] = []
	var marks: Array[float] = []
	var half := Grid.SIZE * 0.5
	for tile_key: Vector4i in tiles_of_room(id):
		var span := span_of_tile(tile_key)
		for row: int in range(first_row(span, edge), span.x + span.y):
			if data.decode_u32(row * RECORD + 17) != edge:
				break
			var role: int = data[row * RECORD + 1] & ROLE_MASK
			if role == post or (role != door and _role_flags[role] & (KIT | PLAIN) == 0):
				continue
			var at := Vector3(tile_key.z * TILE + data.decode_u16(row * RECORD + 2) / 65535.0 * TILE, 0.0,
				-tile_key.w * TILE - data.decode_u16(row * RECORD + 4) / 65535.0 * TILE)
			var along: float = (into * at).dot(tangent)
			var reach: float = width_of_row(row) * 0.5 / stretched
			var from: float = snappedf(clampf(along - reach, -half, half), 0.05)
			var to: float = snappedf(clampf(along + reach, -half, half), 0.05)
			if to > from and role == door and covered:
				doorways.append(Vector2(from, to))
			elif to > from:
				rows.append(Vector4(from, to, tile_key.y * Grid.LEVEL_HEIGHT + foot_of_row(row) - floor, tile_key.y * Grid.LEVEL_HEIGHT + top_of_row(row) - floor))
				marks.append_array([from, to])
	rows.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.z < b.z)
	marks.sort()
	for i: int in range(marks.size() - 1):
		var middle: float = (marks[i] + marks[i + 1]) * 0.5
		var top: float = 0.0
		for row: Vector4 in rows:
			if row.x <= middle and middle <= row.y and row.z <= maxf(top, STANDS_FROM) + STANDS_FROM:
				top = maxf(top, row.w)
		if marks[i + 1] <= marks[i] or top <= 0.0:
			continue
		if not stood.is_empty() and stood.back()[1] == marks[i] and is_equal_approx(stood.back()[2], top):
			stood.back()[1] = marks[i + 1]
		else:
			stood.append([marks[i], marks[i + 1], top])
	for i: int in range(stood.size() - 1, 0, -1):
		var hole := Vector2(stood[i - 1][1], stood[i][0])
		for doorway: Vector2 in doorways:
			if hole.y > hole.x and doorway.x < hole.y and doorway.y > hole.x:
				stood.insert(i, [hole.x, hole.y, minf(stood[i - 1][2], stood[i][2])])
				break
	return stood

func first_row(span: Vector2i, edge: int) -> int:
	var low: int = span.x
	var high: int = span.x + span.y
	while low < high:
		var middle: int = (low + high) >> 1
		if data.decode_u32(middle * RECORD + 17) < edge:
			low = middle + 1
		else:
			high = middle
	return low

func wall_foot(wall: Array, floor: float) -> float:
	var foot: float = INF
	if not wall.is_empty():
		for level: Array in wall[1]:
			var base: float = int(level[0]) * Grid.LEVEL_HEIGHT + int(level[1]) / 100.0
			if base <= floor + STANDS_FROM:
				foot = minf(foot, base - floor)
	return foot

## The heights each course of `wall` stands between, over `floor`, lowest first.
func wall_heights(wall: Array, floor: float) -> Array[Vector2]:
	var heights: Array[Vector2] = []
	if not wall.is_empty():
		for level: Array in wall[1]:
			var base: float = int(level[0]) * Grid.LEVEL_HEIGHT + int(level[1]) / 100.0
			heights.append(Vector2(base, base + int(level[2]) / 100.0) - Vector2.ONE * floor)
	heights.sort()
	return heights

func kit_way(ways: BakedEdges, id: String, side: int) -> String:
	var key: String = key_of(ways, id, side)
	if key.is_empty() or not draws(key) or kit_edges[edge_index[key]] == 0:
		return ""
	var row: Array = entrances.get(key, [])
	var name: String = str(row[3]) if row.size() > 3 else ""
	return name.trim_prefix("kit:") if not name.is_empty() else "-"

func stands_in_earth(edge: String) -> bool:
	var record := TypedRead.arr(ring_rows, edge)
	return not record.is_empty() and str(record[0]) != "stone"

static func ring_boundaries(ring: Dictionary) -> Dictionary:
	var faces := {}
	for edge: String in ring:
		var record := TypedRead.arr(ring, edge)
		if record.size() < 6 or record[0] != "stone" or not str(record[1]).is_empty() or not bool(record[3]):
			continue
		var flank := str(record[5])
		faces[edge if flank.is_empty() else flank] = [edge, bool(record[2]), str(record[4])]
	return faces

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
		return false
	meshes = PackedStringArray(header.get("meshes", []))
	roles = PackedStringArray(header.get("roles", []))
	edges = PackedStringArray(header.get("edges", []))
	count = int(header.get("count", 0))
	var end: int = 8 + head_size + count * RECORD
	data = raw.slice(8 + head_size, end)
	if data.size() != count * RECORD:
		reason = "records are %d bytes, the header says %d pieces" % [data.size(), count]
		return false
	if not header.get("side_index") is Dictionary:
		reason = "missing side index, rebake side pieces"
		return false
	frames = PackedStringArray(header.get("frames", [""]))
	if not _read_index(header["side_index"], header.get("tiles", [])):
		return false
	entrances = header.get("entrances", {}) as Dictionary if header.get("entrances", {}) is Dictionary else {}
	ring_rows = TypedRead.dict(header, "ring")
	ring_faces = ring_boundaries(ring_rows)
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
	rests = TypedRead.dict(header, "rests").merged(TypedRead.dict(header, "split_spans"))
	inside_only = header.get("inside_only", {}) as Dictionary if header.get("inside_only", {}) is Dictionary else {}
	concealed_frames = header.get("concealed_frames", {}) as Dictionary if header.get("concealed_frames", {}) is Dictionary else {}
	frame_ways = TypedRead.dict(header, "frame_ways")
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
	for field: String in ["flags", "shell", "role_flags", "walls", "tile_edges", "layouts", "shapes"]:
		if not index.get(field, []) is Array:
			reason = "invalid side index " + field
			return false
	var flags := PackedByteArray(index.get("flags", []))
	_taken = PackedByteArray(index.get("shell", []))
	_role_flags = PackedByteArray(index.get("role_flags", []))
	_walls = PackedInt32Array(index.get("walls", []))
	_layouts = index.get("layouts", [])
	_shapes = index.get("shapes", [])
	var tile_edges: Array = index.get("tile_edges", [])
	if _role_flags.size() != roles.size() or flags.size() != edges.size() or _taken.size() != edges.size() or _walls.size() != edges.size() or tile_edges.size() != rows.size():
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
	return _read_tiles(rows, tile_edges)

func _read_tiles(rows: Array, tile_edges: Array) -> bool:
	tiles.clear()
	frame_tiles.clear()
	_room_tiles.clear()
	_posts.clear()
	for i: int in range(rows.size()):
		if not rows[i] is Array or rows[i].size() < 4 or not tile_edges[i] is Array:
			reason = "invalid side tile"
			return false
		var row: Array = rows[i]
		var key := Vector4i(int(row[4]) if row.size() > 5 else 0, int(row[5]) if row.size() > 5 else 0, int(row[0]), int(row[1]))
		var span := Vector2i(int(row[2]), int(row[3]))
		if key.x != 0 or key.y != 0:
			frame_tiles[key] = span
		else:
			tiles[Vector2i(key.z, key.w)] = span
		for value: Variant in tile_edges[i]:
			var edge: int = int(value)
			if edge < 0 or edge >= edges.size():
				reason = "invalid tile edge"
				return false
			add_room_tile(room_a[edge], key)
			add_room_tile(room_b[edge], key)
	return true

func tiles_of_room(room: String) -> Dictionary:
	return _room_tiles.get(room, {})

func forget_tiles_of(room: String) -> void:
	_room_tiles.erase(room)

func add_room_tile(room: String, key: Vector4i) -> void:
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
		known = 1 if BuildingIndex.outer_edge_stands(houses_lit(map), room_a[edge], room_b[edge]) or lit_from(map, room_a[edge], room_b[edge]) or lit_from(map, room_b[edge], room_a[edge]) else 2
		_lit[edge] = known
	return known == 1

func lit_from(map: MapCatalogue, room: String, beyond: String) -> bool:
	return map.drawn(room) and not (away(map, beyond) and BakedRooms.sky(map, room) == BakedRooms.OPEN)

func away(map: MapCatalogue, room: String) -> bool:
	if not map.discovering():
		return false
	var plans := BuildingIndex.in_use(map)
	if not _houses_read or not is_same(plans, _away_plans):
		houses_lit(map)
	if not _indoor.has(room):
		return false
	for house: String in _indoor[room]:
		if not _away.has(house):
			_away[house] = HouseReach.house_away(map, plans, house)
		if _away[house]:
			return true
	return false

func stands(edge: int, map: MapCatalogue) -> bool:
	return closed[edge] == 1 and lit(edge, map)

func drawn_with(edge: int, map: MapCatalogue, body: String) -> bool:
	return map == null or body.is_empty() or on_storey_of(edge, map, body)

func seen_outside(edge: int, map: MapCatalogue) -> bool:
	return on_storey_of(edge, map, "")

func on_storey_of(edge: int, map: MapCatalogue, body: String) -> bool:
	if map.layout.lifted.subs.is_empty():
		return true
	return StoreyRead.drawn_with(map.layout, room_a[edge], body) \
		or (not room_b[edge].is_empty() and StoreyRead.drawn_with(map.layout, room_b[edge], body))

func houses_lit(map: MapCatalogue) -> Dictionary:
	var plans := BuildingIndex.in_use(map)
	if not is_same(plans, _away_plans):
		_away_plans = plans
		_indoor = HouseReach.indoor_houses(plans)
		_away.clear()
	if not _houses_read:
		_houses = BuildingIndex.standing(map)
		_away.clear()
		_houses_read = true
	return _houses

func forget_lit() -> void:
	_lit.fill(0)
	_houses_read = false

func exclude(key: String) -> void:
	var at: int = edge_index.get(key, -1)
	if at >= 0:
		closed[at] = 0

func draws(key: String) -> bool:
	var at: int = edge_index.get(key, -1)
	return loaded and at >= 0 and closed[at] == 1

func lent(key: String) -> bool:
	return str(held.get(key, "")) == LENT

func piece(tile: Vector2i, at: int) -> Dictionary:
	var offset: int = at * RECORD
	return {
		"mesh": meshes[data.decode_u16(offset + MESH_AT)], "role": roles[data[offset + 1] & ROLE_MASK], "closes": data[offset + 1] & CLOSES_BIT != 0,
		"x": tile.x * TILE + data.decode_u16(offset + 2) / 65535.0 * TILE,
		"y": tile.y * TILE + data.decode_u16(offset + 4) / 65535.0 * TILE,
		"z": data.decode_s16(offset + 6) / 100.0, "yaw": data.decode_u16(offset + 8) / 65535.0 * TAU,
		"w": data.decode_u16(offset + 10) / 100.0, "h": data.decode_u16(offset + 12) / 100.0,
		"colour": Color8(data[offset + 14], data[offset + 15], data[offset + 16]), "edge": edges[data.decode_u32(offset + 17)],
		"variant": data[offset]}

func entrance_of(ways: BakedEdges, id: String, side: int) -> Vector2:
	var key: String = key_of(ways, id, side)
	if key.is_empty() or not draws(key) or not entrances.has(key):
		return Vector2(NAN, NAN)
	var row: Array = entrances[key]
	if str(row[2]) == "model":
		return Vector2(NAN, 0.0)
	var along: float = float(row[5]) if row.size() > 5 and room_b[edge_index[key]] == id else float(row[0])
	return Vector2(along * (-1.0 if side % 2 == 0 else 1.0), float(row[1]))

func arch_stands(ways: BakedEdges, id: String, side: int) -> bool:
	var key: String = key_of(ways, id, side)
	return not key.is_empty() and arches.has(key)

func span_of_tile(tile_key: Vector4i) -> Vector2i:
	if tile_key.x != 0 or tile_key.y != 0:
		return frame_tiles.get(tile_key, Vector2i.ZERO)
	return tiles.get(Vector2i(tile_key.z, tile_key.w), Vector2i.ZERO)

static func standing_in(catalogue: MapCatalogue, id: String) -> Dictionary[String, PackedVector3Array]:
	var result: Dictionary[String, PackedVector3Array] = {}
	if id.is_empty() or catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		return result
	if not BakedEdges.stands(catalogue):
		return result
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = null
	if ways != null:
		pieces = ways.bake_pieces as SidePieces if ways.bake_pieces is SidePieces else (of(ways) if ways.loaded() else null)
	if pieces == null or not pieces.loaded:
		return result
	var layout: MapLayout = catalogue.layout
	var frame_idx: int = pieces.frames.find(str(layout.frame_of(id)))
	if frame_idx < 0:
		return result
	var storey: int = layout.storey_of(id)
	var rect: Rect2 = layout.rect_of(id)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return result
	var relief: float = maxf(layout.ground.relief_scale(id), 0.01) if layout.ground != null else 1.0
	var scale_x: float = rect.size.x * relief
	var scale_y: float = rect.size.y * relief
	var centre := Vector2(rect.get_center().x, rect.get_center().y) * Grid.SIZE
	var min_x: float = rect.position.x * Grid.SIZE - STANDING_WIDEST
	var max_x: float = rect.end.x * Grid.SIZE + STANDING_WIDEST
	var min_y: float = rect.position.y * Grid.SIZE - STANDING_WIDEST
	var max_y: float = rect.end.y * Grid.SIZE + STANDING_WIDEST
	var floor_y: float = layout.ground.stand_height(id) if layout.ground != null else float(storey) * Grid.LEVEL_HEIGHT
	var storey_y: float = float(storey) * Grid.LEVEL_HEIGHT
	var tx0: int = int(floorf(min_x / TILE))
	var tx1: int = int(floorf(max_x / TILE))
	var ty0: int = int(floorf(min_y / TILE))
	var ty1: int = int(floorf(max_y / TILE))
	var data: PackedByteArray = pieces.data
	for tx: int in range(tx0, tx1 + 1):
		for ty: int in range(ty0, ty1 + 1):
			var span: Vector2i = pieces.span_of_tile(Vector4i(frame_idx, storey, tx, ty))
			if span.y <= 0:
				continue
			var tile_x: float = float(tx) * TILE
			var tile_y: float = float(ty) * TILE
			for row: int in range(span.x, span.x + span.y):
				var offset: int = row * RECORD
				var px: float = tile_x + data.decode_u16(offset + 2) / 65535.0 * TILE
				if px < min_x or px > max_x:
					continue
				var py: float = tile_y + data.decode_u16(offset + 4) / 65535.0 * TILE
				if py < min_y or py > max_y:
					continue
				var h: float = data.decode_u16(offset + 12) / 100.0
				var radius: float = minf(data.decode_u16(offset + 10) / 200.0, STANDING_WIDEST)
				if h < STANDING_HEIGHT or radius < STANDING_RADIUS:
					continue
				var base: float = storey_y + data.decode_s16(offset + 6) / 100.0
				if base > floor_y + STANDING_VERTICAL or base + h < floor_y - STANDING_VERTICAL + STANDING_HEIGHT:
					continue
				var edge_idx: int = data.decode_u32(offset + 17)
				if edge_idx >= pieces.closed.size() or pieces.closed[edge_idx] != 1:
					continue
				var mesh_idx: int = data.decode_u16(offset + MESH_AT)
				if mesh_idx >= pieces.meshes.size():
					continue
				var mesh_name: String = pieces.meshes[mesh_idx]
				var edge_key: String = pieces.edges[edge_idx]
				if pieces.inside_only.has(edge_key):
					var covered: PackedStringArray = pieces.covered_rooms(catalogue, edge_key)
					if not covered.is_empty() and not (id in covered):
						continue
				var local_x: float = (px - centre.x) / scale_x
				var local_z: float = -(py - centre.y) / scale_y
				var spots: PackedVector3Array = result.get(mesh_name, PackedVector3Array())
				spots.append(Vector3(local_x, local_z, radius / scale_x))
				result[mesh_name] = spots
	return result

func posts_in(tile_key: Vector4i) -> PackedInt32Array:
	if not _posts.has(tile_key):
		var rows := PackedInt32Array()
		var span := span_of_tile(tile_key)
		var role := roles.find(POST)
		for row: int in range(span.x, span.x + span.y):
			if data[row * RECORD + 1] & ROLE_MASK == role:
				rows.append(row)
		_posts[tile_key] = rows
	return _posts[tile_key]

func posts_near(tile_key: Vector4i, at: Vector3, reach: float) -> PackedInt32Array:
	var found := PackedInt32Array()
	var spot := Vector2(at.x, -at.z)
	var low := Vector2i(((spot - Vector2.ONE * reach) / TILE).floor())
	var high := Vector2i(((spot + Vector2.ONE * reach) / TILE).floor())
	for x: int in range(low.x, high.x + 1):
		for y: int in range(low.y, high.y + 1):
			for row: int in posts_in(tile_key + Vector4i(0, 0, x, y)):
				var within := Vector2(data.decode_u16(row * RECORD + 2), data.decode_u16(row * RECORD + 4)) / 65535.0
				if ((Vector2(x, y) + within) * TILE).distance_to(spot) <= reach:
					found.append(row)
	return found

func edge_of_row(row: int) -> String:
	return edges[data.decode_u32(row * RECORD + 17)]

func foot_of_row(row: int) -> float:
	return data.decode_s16(row * RECORD + 6) / 100.0

func width_of_row(row: int) -> float:
	return data.decode_u16(row * RECORD + 10) / 100.0

func top_of_row(row: int) -> float:
	return (data.decode_s16(row * RECORD + 6) + data.decode_u16(row * RECORD + 12)) / 100.0

func side_rows(id: String, edge: int) -> PackedInt32Array:
	var rows := PackedInt32Array()
	for tile_key: Vector4i in tiles_of_room(id):
		var span: Vector2i = span_of_tile(tile_key)
		for row: int in range(span.x, span.x + span.y):
			if data.decode_u32(row * RECORD + 17) == edge:
				rows.append(row)
	return rows

func place_of_row(id: String, row: int) -> Vector3:
	for tile_key: Vector4i in tiles_of_room(id):
		var span: Vector2i = span_of_tile(tile_key)
		if row >= span.x and row < span.x + span.y:
			return Vector3(tile_key.z * TILE + data.decode_u16(row * RECORD + 2) / 65535.0 * TILE, 0.0,
				-tile_key.w * TILE - data.decode_u16(row * RECORD + 4) / 65535.0 * TILE)
	return Vector3.INF

func reaches(row: int, normal: Vector3) -> Vector2:
	var offset: int = row * RECORD
	if not roles[data[offset + 1] & ROLE_MASK] in ["kit_wall", "kit_lining", "kit_plain"]:
		return Vector2(-1.0, -1.0)
	var mesh_name: String = meshes[data.decode_u16(offset + MESH_AT)]
	var facts: Variant = kit_meshes.get(mesh_name)
	var base: Mesh = _kit_base_mesh(mesh_name, facts as Dictionary) if facts is Dictionary else null
	if base == null:
		return Vector2(-1.0, -1.0)
	var box: AABB = base.get_aabb()
	var scale_z: float = float((facts as Dictionary)["flat"]) if (facts as Dictionary).has("flat") else float((facts as Dictionary).get("depth", 1.0))
	if scale_z <= 0.0:
		scale_z = 1.0
	var front: float = maxf(0.0, -box.position.z * scale_z)
	var back: float = maxf(0.0, box.end.z * scale_z)
	return Vector2(front, back) if aligned(row, normal) else Vector2(back, front)

func aligned(row: int, normal: Vector3) -> bool:
	var yaw: float = data.decode_u16(row * RECORD + 8) / 65535.0 * TAU
	return Vector3(sin(yaw), 0.0, cos(yaw)).dot(normal) >= 0.0

func wall_face_depths(ways: BakedEdges, id: String, side: int, normal: Vector3) -> Vector2:
	var key: String = key_of(ways, id, side)
	if key.is_empty() or not draws(key):
		return Vector2(-1.0, -1.0)
	var jamb := Vector2(-1.0, -1.0)
	var wall := Vector2(-1.0, -1.0)
	for row: int in side_rows(id, edge_index[key]):
		var pair: Vector2 = reaches(row, normal)
		if pair.x < 0.0:
			continue
		var facing: bool = aligned(row, normal)
		var mesh_name: String = meshes[data.decode_u16(row * RECORD + MESH_AT)]
		if "wall-half" in mesh_name or "wall_half" in mesh_name:
			if facing or pair.x > 0.0:
				jamb.x = maxf(jamb.x, pair.x)
			if not facing or pair.y > 0.0:
				jamb.y = maxf(jamb.y, pair.y)
		else:
			if facing or pair.x > 0.0:
				wall.x = maxf(wall.x, pair.x)
			if not facing or pair.y > 0.0:
				wall.y = maxf(wall.y, pair.y)
	if jamb.x >= 0.0 or jamb.y >= 0.0 or wall.x >= 0.0 or wall.y >= 0.0:
		return Vector2(jamb.x if jamb.x >= 0.0 else maxf(wall.x, 0.0), jamb.y if jamb.y >= 0.0 else maxf(wall.y, 0.0))
	return Vector2(-1.0, -1.0)

class Stuff:
	extends RefCounted
	var rough: bool = false
	var window: float = 0.0

var _stuffs: Dictionary[String, Stuff] = {}

func stuff_of(mesh_name: String) -> Stuff:
	var kept: Stuff = _stuffs.get(mesh_name)
	if kept != null:
		return kept
	var made := Stuff.new()
	made.rough = WallKits.bare_rock(mesh_name.trim_prefix("kit:").get_slice(":", 0))
	made.window = window_share(mesh_name)
	_stuffs[mesh_name] = made
	return made

static func window_share(mesh_name: String) -> float:
	var file: String = mesh_name.trim_suffix(":m").trim_suffix(":lining").trim_prefix("kit:")
	for own: String in WallKits.windows():
		if WallKits.kit_file(own) == file:
			return float(WallKits.windows()[own])
	return 0.0

func wall_parts(ways: BakedEdges, layout: MapLayout, id: String, side: int) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var rect: Rect2 = layout.rect_of(id)
	var cells: Vector2 = Vector2(rect.size.y, rect.size.x) if side % 2 == 0 else rect.size
	var normal: Vector3 = RectIndex.side_normal(side)
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var centre := Vector3(rect.get_center().x, 0.0, -rect.get_center().y) * Grid.SIZE
	var deep: float = MapLayout.room_scale(layout, id) / cells.y
	for key: String in keys_along(ways, layout, id, side):
		if key.is_empty() or not draws(key):
			continue
		var found: Array[Dictionary] = []
		var holes: Array[Dictionary] = []
		var plain: float = INF
		for row: int in side_rows(id, edge_index[key]):
			var reach: float = reaches(row, normal).x
			if reach <= PIER_REACH:
				continue
			var offset: int = row * RECORD
			var along: float = (place_of_row(id, row) - centre).dot(tangent)
			var half: float = data.decode_u16(offset + 10) / 200.0
			var mesh_name: String = meshes[data.decode_u16(offset + MESH_AT)]
			var stuff: Stuff = stuff_of(mesh_name)
			plain = minf(plain, reach)
			found.append({"from": (along - half) / cells.x, "to": (along + half) / cells.x,
				"face": Grid.SIZE * 0.5 - reach * deep, "kind": "wall", "reach": reach,
				"rough": stuff.rough})
			var share: float = stuff.window
			if share > 0.0:
				var hole: float = share * half * 2.0 / float((kit_meshes[mesh_name] as Dictionary)["width"])
				holes.append({"from": (along - hole) / cells.x, "to": (along + hole) / cells.x, "face": Grid.SIZE * 0.5 - reach * deep, "kind": "window"})
		for part: Dictionary in found:
			if part["kind"] == "wall" and float(part["reach"]) > plain + PIER_REACH:
				part["kind"] = "pier"
		parts.append_array(found)
		parts.append_array(holes)
	return parts

const PIER_REACH: float = 0.1

static func _kit_base_mesh(mesh_name: String, facts: Dictionary) -> Mesh:
	if facts.has("look"):
		return WallPieces.mesh(str(facts.get("piece", "")), str(facts["look"]))
	return CaveKit.loaded(CaveKit.DRAWN_KEY + mesh_name.trim_suffix(":m").get_slice(":", 1), str(facts.get("path", "")))

static func window_spot(catalogue: MapCatalogue, id: String, side: int) -> Vector3:
	if not WayRecords.ours(catalogue):
		return Vector3.INF
	var rows: Dictionary = WayRecords.sides(catalogue)
	for pair: Array in WayRecords.sides_of(catalogue, id):
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str(pair[0])), "faces"), str(pair[1]))
		var window: Dictionary = TypedRead.dict(face, "window")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not window.has("at") or not TypedRead.flag(face, "exit") or TypedRead.flag(face, "secret") \
				or WayRecords.unseen(face):
			continue
		var at: Array = window["at"]
		return Vector3(float(at[0]), 0.0, -float(at[1]))
	return Vector3.INF

static func opened_door(catalogue: MapCatalogue, id: String, side: int) -> Vector3:
	var layout: MapLayout = catalogue.layout
	var door: Vector3 = RectIndex.door_local(layout, id, side)
	if not WayRecords.ours(catalogue):
		return door
	var rows: Dictionary = WayRecords.sides(catalogue)
	for pair: Array in WayRecords.sides_of(catalogue, id):
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str(pair[0])), "faces"), str(pair[1]))
		var window: Dictionary = TypedRead.dict(face, "window")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not window.has("at") or not TypedRead.flag(face, "exit") or TypedRead.flag(face, "secret"):
			continue
		var ways: BakedEdges = BakedEdges.of(catalogue)
		var centre: float = MapRoomView.opening_centre(layout, SidePieces.of(ways), ways, id, id, side, window)
		var size: Vector2 = layout.rect_of(id).size
		var axis: int = 0 if side % 2 == 1 else 2
		var length: float = size.x if axis == 0 else size.y
		door[axis] = centre / length
		var gate: Vector3 = gem_gate(layout, id, side)
		if gate.is_finite() and not is_zero_approx(centre) and str(TypedRead.dict(rows, str(pair[0])).get("drawer", "")).begins_with("model:"):
			var reach: float = maxf(0.0, length * Grid.SIZE - float(window.get("width", 0.0))) * 0.5
			door[axis] = clampf(gate[axis] * length, -reach, reach) / length
		break
	return door

static func gem_gate(layout: MapLayout, id: String, side: int) -> Vector3:
	if layout.ground == null or layout.ground.land.surface == null:
		return Vector3.INF
	for approach: Dictionary in TypedRead.arr(layout.ground.land.surface.socket_of(id), "approaches"):
		var out: Array = approach.get("out", [0.0, 0.0])
		if str(approach.get("room", "")) != id or TypedRead.flag(approach, "climb") or Vector2(float(out[0]), float(out[1])) != INWARD[side]:
			continue
		var at: Array = approach["at"]
		var cell: Vector3i = layout.cell_of(id)
		var own := Transform3D(RectIndex.size_basis(layout, id), RectIndex.size_offset(layout, id))
		return own.affine_inverse() * Vector3((float(at[0]) - cell.x) * Grid.SIZE, 0.0, -(float(at[1]) - cell.y) * Grid.SIZE)
	return Vector3.INF
