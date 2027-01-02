class_name SideDraw
extends WindowHook

const KIND_OF: Dictionary[String, String] = {
	"rock": "rock", "stone": "rock", "rubble": "rock", "log": "log", "wall": "wall", "fence": "fence_post_rail", "mound": "mound",
	"tuft": "mound", "reed": "", "snow": "snow", "ice": "ice", "tree": "", "post": "", "lintel": "", "step": "", "cobble": "",
	"mouth": "", "scree": "rock", "thicket": "mound", "lip_crag": "rock", "crown": "", "limb": "", "field_wall": "wall", "field_wall_short": "wall",
	"wall_broken": "wall", "fence_fallen": "fence_post_rail", "ruin_run": "wall", "ruin_breach": "wall", "ruin_run_numenorean": "wall",
}
const CONIFERS: JSON = preload("res://data/render/side_conifers.json")
const FAMILIES: JSON = preload("res://data/props/side_families.json")
const STAND_INS: JSON = preload("res://data/render/fence_stand_ins.json")
const VARIANT: String = "#"
const REGION: String = "~"
const MODEL_TRIAL_ENV: String = "INDEMMA_SIDE_MODELS"
const LEAFY: PackedStringArray = ["thicket"]
const TREES: Array[String] = ["tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d",
	"tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d",
	"tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d", "tree_pine", "tree_pine_b", "tree_pine_c", "tree_pine"]
const UNDERGROWTH: PackedStringArray = ["tuft", "thicket"]
const UNDERGROWTH_VALUE: float = 0.46
const UNDERGROWTH_SATURATION: float = 0.32
const THIN: Dictionary[String, float] = {"lintel": 0.35, "limb": 0.38}
const LIMB_MATERIAL: StandardMaterial3D = preload("res://data/render/material_kinds/textured_0.tres")
const LIMB_LONG: Resource = preload("res://src/runtime/world/limb_long.tres")
const LIMB_SHORT: Resource = preload("res://src/runtime/world/limb_short.tres")
const LIMB_BARK_MEAN: Color = Color(0.3489, 0.2900, 0.2333)
const LIMB_PIXELS: Array[float] = [9.0, 3.5]
const CANOPY_PIECES: PackedStringArray = ["crown", "limb"]
const LEAF_PLANTS: PackedStringArray = ["crown", "tuft", "thicket"]
const DEEPER: Dictionary[String, float] = {"ruin_run": 1.6, "ruin_breach": 1.6, "ruin_run_numenorean": 1.4, "ice": 0.6, "fence": 1.6}
const LOW_LOOK: Dictionary[String, Dictionary] = {"ice": {1: Color(0.5, 0.56, 0.64)}}
const LOW_SATURATION: float = 0.65
const SMALL: PackedStringArray = ["stone", "tuft", "rubble", "step", "cobble", "scree"]
const PARTS: int = 4
const PART: float = SidePieces.TILE / PARTS
const CLOSING: String = ":closes"
const KEEP_MARGIN: float = 64.0
const FACT_TREE: String = "tree:"
const BYTES_A_FRAME: int = 1 << 20
const UPLOAD_USEC: int = 1000
const SPENT_KEPT: int = 4096
const EMPTY_POSED: Dictionary = {"layers": {}, "banks": [], "kits": [], "lines": {}, "edges": []}
const ROWS_SHOWN: int = 1
const BANKS_SHOWN: int = 2
const HOUSE_SHOWN: int = 4
const OPENED: int = 8
const META_ROW: StringName = &"side_row"
const META_STRIDE: StringName = &"side_stride"
const META_BANK_EDGE: StringName = &"side_bank_edge"
const WAY_FRAME: String = ":way:"
const WAY_FRAME_ROLES: PackedStringArray = ["frame", "lintel", "mouth"]
const FRAME_EDGE_META: StringName = &"side_frame_edge"
const FRAME_HOLDER: String = "WayFrame_"

var shown: bool = true
var detail: String = ""
var pieces: SidePieces = null
var region_patches: Dictionary = {}
var built: Dictionary[Vector4i, Node3D] = {}
var instances: int = 0
var layers: int = 0
var catalogue: MapCatalogue = null
var _policy: DiscoveryPolicy = null
var _map_revision: int = -1
var _sight_revision: int = -1
var _seen: Dictionary[String, bool] = {}
var _body: String = ""
var _body_key: String = "-"
var _here := Vector2(INF, INF)
var _reach: float = 0.0
var _frame: int = 0
var _seen_frame: StringName = MapLayout.WORLD
var _unsure: Dictionary[StringName, bool] = {}
var _storeys: Array[int] = [0]
var _grade_doors: Array[String] = []
var _grade_tiles: Dictionary[Vector4i, bool] = {}
var _origin := Vector3i(1 << 30, 0, 0)
var _meshes: Dictionary[String, Mesh] = {}
var _facts: Dictionary = {}
var _dial: Dictionary = {}
var _dial_source: Dictionary = {}
var _fill := SideFill.new()
var masks: Dictionary[Vector4i, PackedByteArray] = {}
var _wanted: Array[Vector4i] = []
var outdated_tiles: Array[Vector4i] = []
var _ring_dirty: bool = true
var roofing: WindowRoofs
var _kits := SideKitDraw.new()
var _shell := CaveShellDraw.new()
var _trees_seen: String = "-"
var _looks: Dictionary = {}
var _material: Material = null
var _room_now: String = ""
var _lids: int = 0

func _init() -> void:
	name = "SideDraw"
	add_child(_shell)

func attach(to: MapWindow) -> void:
	super.attach(to)
	to.cache.released.connect(on_released)

func _exit_tree() -> void:
	_fill.reset()

func on_released(frame: StringName, _storey: int) -> void:
	_unsure[frame] = true

func drop_unkept() -> void:
	if attached.active_frame != _seen_frame:
		_unsure[_seen_frame] = true
		_seen_frame = attached.active_frame
	for frame: StringName in _unsure:
		if frame != attached.active_frame and not attached.cache.keeps_visited(frame):
			drop_frame(frame)
	_unsure.clear()

func drop_frame(frame: StringName) -> void:
	_shell.forget(str(frame))
	var at: int = pieces.frames.find(str(frame)) if pieces != null else -1
	if at <= 0:
		return
	for key: Vector4i in built.keys():
		if key.x == at:
			release(key)
	_ring_dirty = true

func _process(_delta: float) -> void:
	FrameBudget.begin(&"side_draw")
	var window: MapWindow = attached
	if window != null:
		drop_unkept()
	if window != null and window.catalogue != null and window.overlay != null:
		FrameBudget.begin(&"side_draw.table")
		var ways: BakedEdges = BakedEdges.of(window.catalogue)
		var table: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
		FrameBudget.end(&"side_draw.table")
		FrameBudget.begin(&"side_draw.index")
		take_pieces(table)
		FrameBudget.end(&"side_draw.index")
		catalogue = window.catalogue
		FrameBudget.begin(&"side_draw.trees")
		follow_trees()
		FrameBudget.end(&"side_draw.trees")
		var here: Vector3 = window.center(window.current) if window.catalogue.room_table.has(window.current) else Vector3.ZERO
		var centre := Vector2(here.x + window.origin.x * Grid.SIZE, -here.z + window.origin.y * Grid.SIZE)
		FrameBudget.begin(&"side_draw.fill")
		follow_fill(centre, pieces.frames.find(str(window.active_frame)) if pieces != null else 0)
		FrameBudget.end(&"side_draw.fill")
		visible = shown and window.details_shown
		if not visible or pieces == null:
			_near_since = -1
		if visible and pieces != null:
			FrameBudget.begin(&"side_draw.place")
			var storeys: Array[int] = window.storeys_drawn()
			follow_frame(pieces.frames.find(str(window.active_frame)), storeys, window.side_rooms)
			follow_origin(window.origin)
			FrameBudget.end(&"side_draw.place")
			FrameBudget.begin(&"side_draw.shell")
			pieces.use_shells(TileStore.of(window.catalogue))
			_shell.follow(pieces.shells(), str(window.active_frame), storeys, window.origin, here, window)
			_shell.cut_holes(window.views, window.to_global(here), window.catalogue, window.views_serial)
			var shown_sight: Array[String] = window.wall_fade.shown_sight_rooms(window.sight_rooms) if window.wall_fade != null else window.sight_rooms
			var hidden_sight: Array[String] = window.wall_fade.hidden_sight_list() if window.wall_fade != null else [] as Array[String]
			_shell.follow_cells(window.catalogue, storeys, shown_sight, hidden_sight)
			if window.catalogue.room_table.has(window.current):
				_shell.clear_to(window.to_global(here) + Vector3.UP)
			FrameBudget.end(&"side_draw.shell")
			FrameBudget.begin(&"side_draw.follow")
			follow_discovery()
			follow_body(window.current)
			follow_hidden_sight(window.wall_fade.hidden_sight_rooms if window.wall_fade != null else {})
			follow_inside(window.inside_room(), window.current, roofing.undrawn if roofing != null else Callable(), roofing.walls_state() if roofing != null else 0)
			FrameBudget.end(&"side_draw.follow")
			follow_ring(centre, window.budget)
			if _kits.looks_waiting():
				var looks_left: int = window.budget.take(&"side_draw.looks", MapWindow.PRIORITY_PREFETCH)
				if looks_left > 0:
					var started: int = Time.get_ticks_usec()
					FrameBudget.begin(&"side_draw.looks")
					_kits.build_looks(pieces, started + looks_left)
					FrameBudget.end(&"side_draw.looks")
					window.budget.spent(&"side_draw.looks", Time.get_ticks_usec() - started)
			FrameBudget.begin(&"side_draw.fade")
			var fade: WallFade = window.wall_fade
			var camera: Camera3D = fade.last_camera if fade != null and is_instance_valid(fade.last_camera) else null
			var over_rooms: Dictionary = fade.over_rooms if fade != null else {}
			var cut_rooms: Dictionary = fade.cut_rooms if fade != null else {}
			var crowned: Dictionary[String, bool] = {}
			if fade != null:
				crowned = fade.crowned_rooms()
			var key: Array = fade_key(camera, fade.last_focus if camera != null else Vector3.ZERO, window.transparent_walls, here, window.current, over_rooms, cut_rooms)
			key.append(crowned.hash())
			if key != _fade_key:
				_fade_key = key
				if fade != null:
					if SideKitDraw.fade(built, camera, fade.last_focus, window.transparent_walls, fade.kit_faded_rooms, window.catalogue.layout, over_rooms, cut_rooms, crowned):
						fade.kit_walls_changed()
				if window.catalogue.room_table.has(window.current):
					SideKitDraw.fade_over(built, window.to_global(here), camera if window.transparent_walls else null)
			FrameBudget.end(&"side_draw.fade")
	FrameBudget.end(&"side_draw")

var _hidden_sight: Dictionary[String, bool] = {}
var _fade_key: Array = []
var tiles_version: int = 0

func fade_key(camera: Camera3D, focus: Vector3, transparent: bool, here: Vector3, room: String, over_rooms: Dictionary = {}, cut_rooms: Dictionary = {}) -> Array:
	var lens: Array = [camera.global_transform, camera.projection, camera.size, camera.fov] if camera != null else []
	return [lens, focus, transparent, here, room, _frame, _storeys, _origin, tiles_version, over_rooms.hash(), cut_rooms.hash()]

func follow_frame(frame: int, storeys: Array[int], doors: Array[String] = []) -> void:
	if frame == _frame and storeys == _storeys and doors == _grade_doors:
		return
	_ring_dirty = true
	_near_since = -1
	_last_near_ms = -1
	_frame = frame
	_storeys = storeys.duplicate()
	var affected := _grade_tiles.keys()
	_grade_doors.assign(doors)
	_grade_tiles.clear()
	for room: String in doors:
		for tile: Vector4i in pieces.tiles_of_room(room):
			if tile.x == frame and tile.y not in storeys:
				_grade_tiles[tile] = true
				if tile not in affected:
					affected.append(tile)
	_fade_key = []
	for key: Vector4i in built:
		built[key].visible = shown_tile(key)
	if not affected.is_empty():
		remask(affected)

func shown_tile(tile: Vector4i) -> bool:
	return tile.x == _frame and (tile.y in _storeys or _grade_tiles.has(tile))

func grade_edge(tile: Vector4i, edge: int) -> bool:
	if not _grade_tiles.has(tile):
		return true
	for room: String in [pieces.room_a[edge], pieces.room_b[edge]]:
		if not room.is_empty() and room in _grade_doors and not _hidden_sight.has(room):
			return true
	return false

func follow_origin(origin: Vector3i) -> void:
	if origin == _origin:
		return
	_origin = origin
	for tile: Vector4i in built:
		built[tile].position = tile_position(tile)

static func key_of(tile: Vector2i, frame: int = 0, storey: int = 0) -> Vector4i:
	return Vector4i(frame, storey, tile.x, tile.y)

func follow_trees() -> void:
	var trees: String = NatureMeshes.made_for() + "|" + OS.get_environment(NatureKit.TREE_TRIAL_ENV)
	trees += "|" + OS.get_environment(MODEL_TRIAL_ENV)
	if trees == _trees_seen:
		return
	NatureMeshes.follow_build()
	_trees_seen = trees
	_looks = NatureKit.trial_looks().duplicate(true)
	_looks.make_read_only()
	_reset_models()

func _reset_models() -> void:
	clear()
	_fill.reset()
	_meshes.clear()
	_facts = {}

func take_pieces(wanted: SidePieces) -> void:
	if is_same(wanted, pieces):
		return
	_reset_models()
	_grade_doors.clear()
	_grade_tiles.clear()
	pieces = wanted
	_kits.use(wanted)

func follow_fill(near: Vector2, frame: int) -> void:
	if pieces == null or catalogue == null:
		return
	_fill.aim(frame, near)
	var source: Dictionary = DistanceDial.numbers(catalogue)
	if not is_same(source, _dial_source):
		_dial_source = source
		_dial = source.duplicate(true)
		_dial.make_read_only()
		if _fill.stage != SideFill.IDLE:
			start_fill(near, frame, true)
			return
	if _fill.stage == SideFill.IDLE:
		start_fill(near, frame)
	elif _fill.filling():
		_fill.step(self)
	take_filled()

func take_filled() -> void:
	var filled: Array[Vector4i] = _fill.take_finished()
	if filled.is_empty():
		return
	for tile: Vector4i in filled:
		if built.has(tile):
			release(tile)
	_ring_dirty = true

static func conifers_of(rooms: RoomTable, table: SidePieces, looks: Dictionary, stands: Array) -> Dictionary[int, String]:
	var found: Dictionary[int, String] = {}
	var allowed := TypedRead.arr(looks, "2")
	for stand: Dictionary in stands:
		var model: String = stand["model"]
		if model not in allowed:
			continue
		var server: String = stand["server"]
		var room := rooms.by_server(server)
		if room.is_empty():
			continue
		var key := "%s:%s|" % [room, stand["side"]]
		if table.edge_index.has(key):
			found[table.edge_index[key]] = model
	found.make_read_only()
	return found

func start_fill(near: Vector2, frame: int, keep_drawn: bool = false) -> void:
	var leans := region_leans()
	var stands := TypedRead.arr(CONIFERS.data as Dictionary, "stands")
	leans["conifers"] = conifers_of(catalogue.room_table, pieces, _looks, stands)
	leans["planted"] = SideFill.planted_spots(catalogue, attached.overlay if attached != null else null)
	leans["near"] = stand_in_rooms(catalogue, attached.overlay if attached != null else null)
	_fill.start(MapBake.in_map(catalogue, SideChunks.FILE), pieces, near, frame, _dial, _looks, leans, keep_drawn)

func fill_now(near: Vector2 = Vector2.ZERO, frame: int = 0) -> void:
	follow_fill(near, frame)
	_fill.fill_now(self)
	follow_fill(near, frame)

func fill() -> SideFill:
	return _fill

func follow_discovery() -> void:
	if pieces == null:
		return
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue) if catalogue != null else null
	if policy == null:
		if _policy == null and _map_revision == 0 and _sight_revision == 0:
			return
		_policy = null
		_map_revision = 0
		_sight_revision = 0
		_seen.clear()
		pieces.forget_lit()
		remask(built.keys())
		return
	if is_same(policy, _policy) and policy.map_revision == _map_revision and policy.sight_revision == _sight_revision:
		return
	var whole: bool = not is_same(policy, _policy) or _map_revision < 0 or _map_revision < policy.configured_at
	var rooms: Dictionary[String, bool] = {}
	if not whole and policy.map_revision != _map_revision:
		for change: Array in policy.changes_since(_map_revision):
			rooms[str(change[2])] = true
	if not whole and policy.enabled and policy.sight_revision != _sight_revision:
		for room: String in _seen:
			if not policy.seen.has(room):
				rooms[room] = true
		for room: String in policy.seen:
			if not _seen.has(room):
				rooms[room] = true
	_policy = policy
	_map_revision = policy.map_revision
	_sight_revision = policy.sight_revision
	_seen = policy.seen.duplicate()
	if not whole and rooms.is_empty():
		return
	pieces.forget_lit()
	if whole:
		renew_walls(built.keys())
		remask(built.keys())
		return
	var affected: Dictionary[Vector4i, bool] = {}
	var told: Array[String] = []
	told.assign(rooms.keys())
	var none: Array[String] = []
	var near := told + BuildingIndex.houses_seen_from(catalogue, told) + DiscoveryNeighbours.behind_hidden_ways(catalogue, told, none)
	for room: String in near + HouseKitRoofs.housemates(near):
		for tile: Vector4i in pieces.tiles_of_room(room):
			if built.has(tile):
				affected[tile] = true
	renew_walls(affected.keys())
	remask(affected.keys())

func renew_walls(tiles: Array) -> void:
	for tile: Vector4i in tiles:
		var node: Node3D = built.get(tile)
		if node != null and tile not in outdated_tiles and SideKitDraw.outdated(node, catalogue):
			outdated_tiles.append(tile)
	outdated_tiles.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return centre_of(a).distance_squared_to(_here) < centre_of(b).distance_squared_to(_here))

func _renew_tile(tile: Vector4i, id: int) -> void:
	var node: Node3D = built.get(tile)
	if node != null and node.get_instance_id() == id:
		_mesh_waits += 1
		_fill.again(tile)

func follow_body(body: String) -> void:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout == null:
		return
	var key: String = "%s:%d" % [layout.space_of(body), int(layout.lifted.subs[body])] if layout.lifted.subs.has(body) else ""
	if key == _body_key:
		return
	_body_key = key
	_body = body
	if pieces == null:
		return
	var affected: Dictionary[Vector4i, bool] = {}
	for room: String in layout.lifted.subs:
		for tile: Vector4i in pieces.tiles_of_room(room):
			if built.has(tile):
				affected[tile] = true
	remask(affected.keys())

var _leaves_for: Array = []

func follow_inside(room: String, standing: String = "", undrawn: Callable = Callable(), lids: int = 0) -> void:
	_room_now = room if standing.is_empty() else standing
	if is_inside_tree():
		var leaves_for: Array = [room, _room_now, lids]
		InsideOnly.follow(get_tree(), room, _room_now, undrawn, leaves_for != _leaves_for)
		_leaves_for = leaves_for
	_kits.undrawn = undrawn
	if room == _kits.here and _room_now == _kits.standing and lids == _lids:
		return
	_lids = lids
	_kits.here = room
	_kits.standing = _room_now
	_fade_key = []
	SideKitDraw.follow_inside(built, room, _room_now, undrawn)

func follow_hidden_sight(hidden: Dictionary) -> void:
	if hidden == _hidden_sight:
		return
	var changed: Dictionary[String, bool] = {}
	for id: String in _hidden_sight:
		if not hidden.has(id):
			changed[id] = true
	var next_hidden: Dictionary[String, bool] = {}
	for id: Variant in hidden:
		var key: String = str(id)
		next_hidden[key] = true
		if not _hidden_sight.has(key):
			changed[key] = true
	_hidden_sight = next_hidden
	if pieces == null or changed.is_empty():
		return
	var affected: Dictionary[Vector4i, bool] = {}
	for room: String in changed:
		for tile: Vector4i in pieces.tiles_of_room(room):
			if built.has(tile):
				affected[tile] = true
	remask(affected.keys())

func hidden_by_sight(edge: int) -> bool:
	var a: String = pieces.room_a[edge]
	var b: String = pieces.room_b[edge]
	if a.is_empty() and b.is_empty():
		return false
	return (a.is_empty() or _hidden_sight.has(a)) and (b.is_empty() or _hidden_sight.has(b))

func shows(edge: int) -> bool:
	if not _hidden_sight.is_empty() and hidden_by_sight(edge):
		return false
	return pieces.stands(edge, catalogue) and pieces.drawn_with(edge, catalogue, _body)

func mask_of(tile: Vector4i, posed: Dictionary) -> PackedByteArray:
	var edges := PackedInt32Array(posed["edges"])
	var mask := PackedByteArray()
	mask.resize(edges.size())
	var courses := BuildingIndex.resolved(catalogue, "courses")
	for k: int in edges.size():
		var edge: int = edges[k]
		if edge >= 0 and grade_edge(tile, edge) and shows(edge):
			mask[k] = SharedSides.shown_by(catalogue, pieces.edges[edge], HOUSE_SHOWN) if courses.has(pieces.edges[edge]) else BANKS_SHOWN | (0 if pieces.shell_gap(edge, tile.x) else ROWS_SHOWN)
			if opened(pieces.edges[edge]):
				mask[k] = (mask[k] & ~BANKS_SHOWN) | OPENED
	return mask

func opened(edge: String) -> bool:
	var at: Dictionary = BuriedWays.bare(catalogue)
	return not at.is_empty() and edge.get_slice("|", 1).is_empty() and (at["faces"] as Dictionary).has(edge.get_slice("|", 0))

func cleared(rows: PackedFloat32Array, tile: Vector4i, stride: int) -> PackedFloat32Array:
	var at: Dictionary = BuriedWays.bare(catalogue)
	if at.is_empty() or tile.x != 0:
		return rows
	var out: PackedFloat32Array = rows.duplicate()
	@warning_ignore("integer_division")
	for i: int in out.size() / stride:
		if BuriedWays.bare_at(at, out[i * stride + 3] + tile.z * SidePieces.TILE, out[i * stride + 11] - tile.w * SidePieces.TILE):
			for k: int in 12:
				out[i * stride + k] = 0.0
	return out

func tile_area(tile: Vector4i) -> Rect2:
	return Rect2(tile.z * SidePieces.TILE, -(tile.w + 1) * SidePieces.TILE, SidePieces.TILE, SidePieces.TILE)

func land_changed(areas: Array[Rect2]) -> void:
	var touched: Array = []
	for tile: Vector4i in built:
		if tile.x != 0 or not FoundLand.meets(areas, tile_area(tile).grow(SidePieces.TILE)):
			continue
		touched.append(tile)
		var node: Node3D = built[tile]
		for layer: Node in node.find_children("Side_*", "MultiMeshInstance3D", true, false):
			if not layer.has_meta(META_ROW):
				continue
			var row: Array = layer.get_meta(META_ROW)
			var stride: int = int(layer.get_meta(META_STRIDE))
			(layer as MultiMeshInstance3D).multimesh.buffer = cleared(masked(row[0], row[4], masks[tile], stride), tile, stride)
	remask(touched)
	tiles_version += 1

static func masked(rows: PackedFloat32Array, edges: PackedInt32Array, mask: PackedByteArray, stride: int) -> PackedFloat32Array:
	var out: PackedFloat32Array = rows.duplicate()
	for i: int in edges.size():
		if mask[edges[i]] & ROWS_SHOWN == 0:
			for k: int in 12:
				out[i * stride + k] = 0.0
	return out

func remask(tiles: Array) -> void:
	for tile: Vector4i in tiles:
		var node: Node3D = built.get(tile)
		if node == null:
			continue
		style_frames(node)
		var posed: Dictionary = node.get_meta(&"side_posed")
		var before: PackedByteArray = masks[tile]
		var mask: PackedByteArray = mask_of(tile, posed)
		if mask == before:
			continue
		masks[tile] = mask
		var rows_changed := PackedByteArray()
		rows_changed.resize(mask.size())
		for k: int in mask.size():
			rows_changed[k] = 1 if (mask[k] & ROWS_SHOWN) != (before[k] & ROWS_SHOWN) else 0
		for layer: Node in node.find_children("Side_*", "MultiMeshInstance3D", true, false):
			if not layer.has_meta(META_ROW):
				continue
			var row: Array = layer.get_meta(META_ROW)
			var edges: PackedInt32Array = row[4]
			for local: int in edges:
				if rows_changed[local] == 1:
					var stride: int = int(layer.get_meta(META_STRIDE))
					(layer as MultiMeshInstance3D).multimesh.buffer = cleared(masked(row[0], edges, mask, stride), tile, stride)
					break
		for bank: Node in node.get_children():
			if bank.has_meta(META_BANK_EDGE):
				(bank as Node3D).visible = mask[int(bank.get_meta(META_BANK_EDGE))] & BANKS_SHOWN != 0
		mask_kits(node, mask)
		tiles_version += 1

func mask_kits(node: Node3D, mask: PackedByteArray) -> void:
	for holder: Node in node.get_children():
		mask_holder(holder, mask)

static func side_shown(bits: int, drawn := ROWS_SHOWN | HOUSE_SHOWN) -> bool:
	return bits & drawn != 0 and bits & OPENED == 0

func mask_holder(holder: Node, mask: PackedByteArray) -> void:
	var shown := false
	if holder.has_meta(StreetRow.SIDES_META):
		for local: int in holder.get_meta(StreetRow.SIDES_META) as PackedInt32Array:
			shown = shown or side_shown(mask[local])
	elif holder.has_meta(SideKitDraw.EDGE_META):
		shown = side_shown(mask[int(holder.get_meta(SideKitDraw.EDGE_META))], int(holder.get_meta(SharedSides.SHOWN_META, ROWS_SHOWN | HOUSE_SHOWN)))
	else:
		return
	if shown != bool(holder.get_meta(SideKitDraw.MASKED_META, false)):
		return
	holder.set_meta(SideKitDraw.MASKED_META, not shown)
	for layer: Node in holder.get_children():
		(layer as Node3D).visible = shown and not layer.has_meta("crown_owns")
	_fade_key = []

func kit_prepared(posed: Dictionary) -> Dictionary:
	var groups: Dictionary = {}
	var locals: Dictionary = {}
	for kit: Array in posed["kits"] as Array:
		var row := kit_row(kit)
		if row.is_empty():
			continue
		var edge: String = kit[0]
		if not groups.has(edge):
			groups[edge] = {}
			locals[edge] = int(kit[1])
		groups[edge]["%s|%d|%d" % [kit[3], int(kit[4]), int(kit[5])]] = row
	return {"groups": groups, "locals": locals, "lines": posed["lines"]}

func kit_row(kit: Array, keeps: Callable = Callable()) -> Array:
	var game: int = kit[2]
	var rows: PackedFloat32Array = kit[6]
	var roles: PackedInt32Array = kit[7]
	var kept := PackedFloat32Array()
	var wall_run := true
	for i: int in roles.size():
		if pieces.shell_wall_of(game, roles[i]) or keeps.is_valid() and not keeps.call(pieces.roles[roles[i]], BatchPoses.from_rows(rows, i * 12)):
			continue
		wall_run = wall_run and pieces.roles[roles[i]] == "kit_wall"
		kept.append_array(rows.slice(i * 12, i * 12 + 12))
	if kept.is_empty():
		return []
	var bias: float = kit[8]
	var plan: Rect2 = kit[9]
	if kept.size() != rows.size():
		var list: Array = SideKitDraw.poses_of(kept)
		bias = FarLevels.bias_of(list)
		plan = FarLevels.plan_of(list)
	var look_index: int = kit[4]
	var look: Array = pieces.kit_looks[look_index] if look_index < pieces.kit_looks.size() else []
	return [kit[3], look, int(kit[5]), kept.size() / 12, kept, bias, plan, wall_run]

func beside_steps(posed: Dictionary, tile: Vector4i, beside: Dictionary, edges: PackedStringArray) -> Array[Callable]:
	var steps: Array[Callable] = []
	for kit: Array in posed["kits"] as Array:
		var edge: String = kit[0]
		var named := SharedSides.besides(catalogue, edge)
		for room: String in named:
			if SharedSides.is_baked(TypedRead.dict(named, room)) and edge in edges:
				steps.append(_keep_beside.bind(beside, kit, room, tile))
	return steps

func _keep_beside(beside: Dictionary, kit: Array, room: String, tile: Vector4i) -> int:
	var edge: String = kit[0]
	var record := TypedRead.dict(SharedSides.besides(catalogue, edge), room)
	var row := kit_row(kit, SharedSides.keeps.bind(edge, room, record, tile))
	if row.is_empty():
		return 0
	if not beside.has(edge):
		beside[edge] = {}
	if not beside[edge].has(room):
		beside[edge][room] = {}
	beside[edge][room]["%s|%d|%d" % [kit[3], int(kit[4]), int(kit[5])]] = row
	return 0

func makes_of(posed: Dictionary) -> Array[Callable]:
	var out: Array[Callable] = []
	for key: String in posed["layers"]:
		out.append(_make_layer.bind(key, posed["layers"][key]))
	for bank: Array in posed["banks"] as Array:
		out.append(_make_bank.bind(bank))
	for kit: Array in posed["kits"] as Array:
		out.append(_make_kit.bind(kit))
	return out

func make_now(posed: Dictionary) -> void:
	for make: Callable in makes_of(posed):
		make.call()

func _make_layer(key: String, layer_facts: Dictionary) -> void:
	var mesh: Mesh = mesh_of(shape_of(key))
	layer_facts["mesh"] = mesh
	layer_facts["material"] = layer_material(key, mesh, bool(layer_facts["own"]), bool(layer_facts["dialled"]))

func _make_bank(bank: Array) -> void:
	if bank[1] is Array:
		bank[1] = BankMesh.mesh_of(bank[1] as Array)

func boxes_cut(block: bool) -> bool:
	return _kits.cuts_done(block)

func kit_mesh(mesh_name: String) -> Mesh:
	return _kits.mesh_of(mesh_name, pieces.kit_meshes.get(mesh_name, {}))

func _make_kit(kit: Array) -> void:
	var mesh_name: String = kit[3]
	var facts: Dictionary = pieces.kit_meshes.get(mesh_name, {})
	var shape: Mesh = kit_mesh(mesh_name)
	if TypedRead.flag(facts, "box"):
		_kits.cut_ahead(mesh_name, facts, SideKitDraw.box_sizes(kit[6]).keys())
	var look_index: int = kit[4]
	if shape != null:
		_kits.material_of(shape, mesh_name, pieces.kit_looks[look_index] if look_index < pieces.kit_looks.size() else [], int(kit[5]), facts)

func layer_material(key: String, mesh: Mesh, own: bool, dialled: bool) -> Material:
	if own:
		return null
	var mesh_name: String = base_of(key)
	if mesh_name in CANOPY_PIECES:
		return Palette.crowned(canopy_material(mesh), mesh, 0) if mesh_name == "crown" else canopy_material(mesh)
	return SideDial.material() if dialled else material()

func clear() -> void:
	_near_since = -1
	_last_near_ms = -1
	_wanted.clear()
	_ring_dirty = true
	_policy = null
	_map_revision = -1
	_sight_revision = -1
	_seen.clear()
	_body = ""
	_body_key = "-"
	for tile: Vector4i in built.keys():
		release(tile)

func tile_position(tile: Vector4i) -> Vector3:
	return Vector3(tile.z * SidePieces.TILE - _origin.x * Grid.SIZE, (tile.y - _origin.z) * Grid.LEVEL_HEIGHT, -(tile.w * SidePieces.TILE - _origin.y * Grid.SIZE))

func tiles_waiting() -> bool:
	return visible and work_waits()

func work_waits() -> bool:
	return not (_wanted.is_empty() and outdated_tiles.is_empty() and _steps.is_empty())

func building() -> bool:
	return _fill.filling() or (visible and (work_waits() or (_ring_dirty and not _fill.posed.is_empty())))

func reach_now() -> float:
	return DrawReach.far_reach(detail, DrawReach.in_eyes())

var _near_since: int = -1
var _last_near_ms: int = -1
var _mesh_waits: int = 0
var facts_gen: int = 0
var _upload_worst: int = 0
var _upload_bytes_worst: int = 0
var _upload_spent := PackedInt32Array()
var _steps: Array[Callable] = []
var _steps_tile := Vector4i(-1, 0, 0, 0)

func stream_stats() -> Dictionary:
	return {"side_wait_ms": Time.get_ticks_msec() - _near_since if _near_since >= 0 else -1,
		"side_last_ms": _last_near_ms, "side_jobs": _wanted.size(), "side_mesh_waits": _mesh_waits, "side_fill_ms": _fill.took_ms,
		"side_upload_worst_us": _upload_worst, "side_upload_bytes_worst": _upload_bytes_worst, "side_upload_p90_us": upload_p90()}

func upload_p90() -> int:
	if _upload_spent.is_empty():
		return 0
	var sorted: PackedInt32Array = _upload_spent.duplicate()
	sorted.sort()
	return sorted[mini(sorted.size() - 1, int(sorted.size() * 0.9))]

func follow_ring(centre: Vector2, budget: FrameBudget) -> void:
	var reach: float = reach_now()
	if _ring_dirty or reach != _reach or centre.distance_to(_here) > SidePieces.TILE * 0.25:
		FrameBudget.begin(&"side_draw.free")
		_ring_dirty = false
		_here = centre
		_reach = reach
		for tile: Vector4i in built.keys():
			if tile.x == _frame and not tile_within(tile, centre, reach, true):
				release(tile)
		_wanted = waiting()
		FrameBudget.end(&"side_draw.free")
	draw_under_body(centre, budget)
	if not work_waits():
		return
	if _near_since < 0:
		_near_since = Time.get_ticks_msec()
	var left: int = budget.take(&"side_draw.near", MapWindow.PRIORITY_FILL)
	if left <= 0:
		return
	var started: int = Time.get_ticks_usec()
	var bytes: int = 0
	FrameBudget.begin(&"side_draw.upload")
	var cap: int = mini(left, UPLOAD_USEC)
	while bytes < BYTES_A_FRAME and Time.get_ticks_usec() - started < cap:
		if _steps.is_empty():
			var old: int = outdated_tiles.find_custom(shown_tile)
			if old < 0 and _wanted.is_empty():
				old = outdated_tiles.size() - 1
			if old >= 0:
				var again: Vector4i = outdated_tiles.pop_at(old)
				take_steps(again, renew_steps(again))
				continue
			if _wanted.is_empty():
				break
			var tile: Vector4i = _wanted.pop_front()
			if not built.has(tile):
				take_steps(tile, upload_steps(tile))
			continue
		bytes += int(_steps.pop_back().call())
	FrameBudget.end(&"side_draw.upload")
	var spent: int = Time.get_ticks_usec() - started
	_upload_worst = maxi(_upload_worst, spent)
	_upload_bytes_worst = maxi(_upload_bytes_worst, bytes)
	if _upload_spent.size() >= SPENT_KEPT:
		_upload_spent.remove_at(0)
	_upload_spent.append(spent)
	budget.spent(&"side_draw.near", spent)
	if not work_waits():
		_last_near_ms = Time.get_ticks_msec() - _near_since
		_near_since = -1

func take_steps(tile: Vector4i, steps: Array[Callable]) -> void:
	_steps = steps
	_steps.reverse()
	_steps_tile = tile

func draw_under_body(centre: Vector2, budget: FrameBudget) -> void:
	if not work_waits():
		return
	var body := Rect2(centre - Vector2.ONE * Grid.SIZE, Vector2.ONE * Grid.SIZE * 2.0)
	var started: int = Time.get_ticks_usec()
	FrameBudget.begin(&"side_draw.under_body")
	if not _steps.is_empty() and shown_tile(_steps_tile) and tile_rect(_steps_tile).intersects(body):
		while not _steps.is_empty():
			_steps.pop_back().call()
	for tile: Vector4i in outdated_tiles.filter(func(old: Vector4i) -> bool: return shown_tile(old) and tile_rect(old).intersects(body)):
		renew(tile)
	var at: int = 0
	while at < _wanted.size():
		var tile: Vector4i = _wanted[at]
		if tile_rect(tile).intersects(body):
			_wanted.remove_at(at)
			if not built.has(tile):
				upload(tile)
		else:
			at += 1
	FrameBudget.end(&"side_draw.under_body")
	budget.spent(&"side_draw.under_body", Time.get_ticks_usec() - started)

static func tile_rect(tile: Vector4i) -> Rect2:
	return Rect2(Vector2(tile.z, tile.w) * SidePieces.TILE, Vector2.ONE * SidePieces.TILE)

func draw_near(centre: Vector2) -> void:
	_ring_dirty = true
	follow_ring(centre, FrameBudget.new())
	while not _steps.is_empty():
		_steps.pop_back().call()
	for tile: Vector4i in outdated_tiles.duplicate():
		renew(tile)
	for tile: Vector4i in _wanted:
		if not built.has(tile):
			upload(tile)
	_wanted.clear()

func waiting() -> Array[Vector4i]:
	var missing: Array[Vector4i] = []
	if _frame < 0 or not _here.is_finite():
		return missing
	var radius: float = reach_of_tiles(_reach)
	var first := Vector2i(((_here - Vector2.ONE * radius) / SidePieces.TILE).floor())
	var last := Vector2i(((_here + Vector2.ONE * radius) / SidePieces.TILE).floor())
	for storey: int in _storeys:
		for x: int in range(first.x, last.x + 1):
			for y: int in range(first.y, last.y + 1):
				var tile := Vector4i(_frame, storey, x, y)
				if (not built.has(tile) or (tile == _steps_tile and not _steps.is_empty())) and has_pieces(tile) and within_reach(tile):
					missing.append(tile)
	for tile: Vector4i in _grade_tiles:
		if (not built.has(tile) or (tile == _steps_tile and not _steps.is_empty())) and has_pieces(tile) and within_reach(tile):
			missing.append(tile)
	missing.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return centre_of(a).distance_squared_to(_here) < centre_of(b).distance_squared_to(_here))
	return missing

func posed_of(tile: Vector4i) -> Dictionary:
	return _fill.posed.get(tile, EMPTY_POSED)

func has_pieces(tile: Vector4i) -> bool:
	var posed: Dictionary = posed_of(tile)
	return not ((posed["layers"] as Dictionary).is_empty() and (posed["banks"] as Array).is_empty() and (posed["kits"] as Array).is_empty())

func drawn_keys() -> Array[Vector4i]:
	var keys: Array[Vector4i] = []
	for tile: Vector4i in _fill.posed:
		if shown_tile(tile) and has_pieces(tile):
			keys.append(tile)
	return keys

static func centre_of(tile: Vector4i) -> Vector2:
	return Vector2((tile.z + 0.5) * SidePieces.TILE, (tile.w + 0.5) * SidePieces.TILE)

static func tile_within(tile: Vector4i, here: Vector2, reach: float, standing: bool = false) -> bool:
	return centre_of(tile).distance_to(here) <= reach_of_tiles(reach, standing)

static func reach_of_tiles(reach: float, standing: bool = false) -> float:
	return reach + SidePieces.TILE * 0.75 + (KEEP_MARGIN if standing else 0.0)

static func cells_looked(reach: float) -> float:
	return (reach_of_tiles(reach, true) + SidePieces.TILE * 0.5) / Grid.SIZE

static func walls_reach(room: Rect2, here: Vector2, reach: float, standing: bool = false) -> bool:
	var first := Vector2i((room.position * Grid.SIZE / SidePieces.TILE).floor())
	var last := Vector2i((room.end * Grid.SIZE / SidePieces.TILE).floor())
	for x: int in range(first.x, last.x + 1):
		for y: int in range(first.y, last.y + 1):
			if tile_within(Vector4i(0, 0, x, y), here, reach, standing):
				return true
	return false

func within_reach(tile: Vector4i) -> bool:
	return tile_within(tile, _here, _reach)

func release(tile: Vector4i) -> void:
	var node: Node3D = built.get(tile)
	if node == null:
		return
	uncount(node)
	instances -= int(node.get_meta(&"bank_pieces", 0))
	for holder: Node in node.get_children():
		unfade(holder)
	built.erase(tile)
	outdated_tiles.erase(tile)
	masks.erase(tile)
	if tile == _steps_tile:
		_steps.clear()
	tiles_version += 1
	remove_child(node)
	node.queue_free()

func uncount(part: Node) -> void:
	var row_pieces := TypedRead.int_val(part.get_meta(StreetRow.COUNT_META, 0))
	instances -= row_pieces
	layers -= row_pieces
	for holder: Node in [part] + part.get_children():
		var pieces_held := TypedRead.int_val(holder.get_meta(SideKitDraw.PIECES_META, 0))
		instances -= pieces_held
		layers -= pieces_held
	for child: Node in part.find_children("*", "MultiMeshInstance3D", true, false):
		var layer := child as MultiMeshInstance3D
		if layer != null and not layer.get_parent().has_meta(SideKitDraw.PIECES_META):
			instances -= layer.multimesh.instance_count
			layers -= 1

func unfade(holder: Node) -> void:
	if bool(holder.get_meta("faded", false)) and attached != null and attached.wall_fade != null:
		SideKitDraw.count_faded(holder, false, attached.wall_fade.kit_faded_rooms)

func renew(tile: Vector4i) -> void:
	outdated_tiles.erase(tile)
	for step: Callable in renew_steps(tile):
		step.call()

func renew_steps(tile: Vector4i) -> Array[Callable]:
	var steps: Array[Callable] = []
	var node: Node3D = built.get(tile)
	var edges := SideKitDraw.outdated_edges(node, catalogue) if node != null else PackedStringArray()
	if edges.is_empty():
		return steps
	var posed: Dictionary = node.get_meta(&"side_posed")
	var prepared := prepared_of(posed)
	steps.append_array(beside_steps(posed, tile, prepared[SharedSides.BESIDE], edges))
	for edge: String in edges:
		for owner: String in SharedSides.owners_on(catalogue, edge):
			steps.append(_renew_kits.bind(tile, node, edge, prepared, owner))
	return steps

func _renew_kits(tile: Vector4i, node: Node3D, edge: String, prepared: Dictionary, owner: String) -> int:
	for holder: Node in node.get_children():
		if str(holder.get_meta(SideKitDraw.KEY_META, "")) == edge and str(holder.get_meta(SharedSides.OWNER_META, "")) == owner:
			uncount(holder)
			unfade(holder)
			node.remove_child(holder)
			holder.queue_free()
	var kept := node.get_child_count()
	if (prepared["groups"] as Dictionary).has(edge):
		_add_kits(node, kits_of(tile, edge, prepared, owner))
	for at: int in range(kept, node.get_child_count()):
		var holder := node.get_child(at)
		mask_holder(holder, masks[tile])
		style_part(holder)
		KitLoad.when_in(ModelMeshes.under(holder), _renew_tile.bind(tile, node.get_instance_id()))
	tiles_version += 1
	return 0

static func kits_of(tile: Vector4i, edge: String, prepared: Dictionary, owner: String) -> Dictionary:
	return {"tile": tile, "groups": {edge: prepared["groups"][edge]}, "locals": prepared["locals"], "lines": prepared["lines"], SharedSides.BESIDE: prepared[SharedSides.BESIDE], "owner": owner}

func upload(tile: Vector4i) -> int:
	var bytes: int = 0
	for step: Callable in upload_steps(tile):
		bytes += int(step.call())
	return bytes

func upload_steps(tile: Vector4i) -> Array[Callable]:
	var posed: Dictionary = _fill.posed.get(tile, EMPTY_POSED)
	if facts_stale(posed):
		_fill.again(tile)
		return []
	var node := Node3D.new()
	node.name = "Tile_%d_%d_%d_%d" % [tile.x, tile.y, tile.z, tile.w]
	node.position = tile_position(tile)
	node.visible = false
	node.set_meta(&"side_posed", posed)
	add_child(node)
	built[tile] = node
	masks[tile] = mask_of(tile, posed)
	var steps: Array[Callable] = []
	var made: Dictionary = posed["layers"]
	for key: String in made:
		for part: Vector2i in made[key]["parts"]:
			steps.append(_add_layer.bind(tile, node, key, made[key], part))
	for bank: Array in posed["banks"] as Array:
		if bank[1] != null:
			steps.append(_add_bank.bind(tile, node, bank))
	var prepared := prepared_of(posed)
	steps.append_array(beside_steps(posed, tile, prepared[SharedSides.BESIDE], PackedStringArray((prepared["groups"] as Dictionary).keys())))
	for edge: String in prepared["groups"]:
		for owner: String in SharedSides.owners_on(catalogue, edge):
			steps.append(_add_kits.bind(node, kits_of(tile, edge, prepared, owner)))
	steps.append(_finish_upload.bind(tile, node))
	return steps

func prepared_of(posed: Dictionary) -> Dictionary:
	var prepared: Dictionary = kit_prepared(posed)
	prepared[SharedSides.BESIDE] = {}
	var courses := BuildingIndex.resolved(catalogue, "courses")
	if not courses.is_empty():
		var edges := PackedInt32Array(posed["edges"])
		for k: int in edges.size():
			if edges[k] < 0:
				continue
			var key := pieces.edges[edges[k]]
			if courses.has(key):
				prepared["groups"][key] = {}
				prepared["locals"][key] = k
	return prepared

func _add_layer(tile: Vector4i, node: Node3D, key: String, layer_facts: Dictionary, part: Vector2i) -> int:
	var own: bool = bool(layer_facts["own"])
	var dialled: bool = bool(layer_facts["dialled"])
	var stride: int = 12 + (0 if own else 4) + (4 if dialled else 0)
	var mesh: Mesh = layer_facts["mesh"]
	var layer_material: Material = layer_facts["material"]
	var row: Array = layer_facts["parts"][part]
	var piece_multi := MultiMesh.new()
	piece_multi.transform_format = MultiMesh.TRANSFORM_3D
	piece_multi.use_colors = not own
	piece_multi.use_custom_data = dialled
	piece_multi.mesh = mesh
	piece_multi.instance_count = int(row[1])
	piece_multi.buffer = cleared(masked(row[0], row[4], masks[tile], stride), tile, stride)
	var layer: MultiMeshInstance3D = DrawReach.batch(piece_multi, TypedRead.num_of(row[2]))
	layer.name = "Side_" + key.replace(":", "_").replace(VARIANT, "_v").replace(REGION, "_r_")
	layer.set_meta(META_ROW, row)
	layer.set_meta(META_STRIDE, stride)
	var plan: Rect2 = row[3]
	DrawReach.far(layer, float(row[2]), plan)
	if layer_material != null:
		layer.material_override = layer_material
	DrawReach.none(layer)
	layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if ranged(key) and mesh != null and piece_multi.instance_count > 0:
		var scale: Vector3 = BatchPoses.from_rows(row[0] as PackedFloat32Array, 0).basis.get_scale()
		DrawReach.decor(layer, mesh.get_aabb().get_longest_axis_size() * maxf(scale.x, maxf(scale.y, scale.z)))
	layer.set_meta("decorative", true)
	var parent: Node3D = part_node(node, part)
	if layer_facts.has("frame_edge"):
		var edge: String = str(layer_facts["frame_edge"])
		var holder: Node3D = parent.get_node_or_null(frame_holder_name(edge)) as Node3D
		if holder == null:
			holder = Node3D.new()
			holder.name = frame_holder_name(edge)
			holder.set_meta(FRAME_EDGE_META, edge)
			holder.set_meta(InsideOnly.STANDING, true)
			parent.add_child(holder)
			style_frame_holder(holder)
		holder.add_child(layer)
	else:
		parent.add_child(layer)
	layers += 1
	instances += int(row[1])
	return (row[0] as PackedFloat32Array).size() * 4

func _add_bank(tile: Vector4i, node: Node3D, bank: Array) -> int:
	var piece := MeshInstance3D.new()
	piece.name = "Side_bank"
	piece.mesh = bank[1]
	piece.material_override = material()
	DrawReach.none(piece)
	piece.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	piece.set_meta("decorative", true)
	piece.set_meta(META_BANK_EDGE, int(bank[0]))
	piece.visible = masks[tile][int(bank[0])] & BANKS_SHOWN != 0
	node.add_child(piece)
	node.set_meta(&"bank_pieces", int(node.get_meta(&"bank_pieces", 0)) + int(bank[2]))
	instances += int(bank[2])
	return int(bank[3])

func _add_kits(node: Node3D, prepared: Dictionary) -> int:
	var made: Vector2i = _kits.build(pieces, node, prepared, catalogue)
	instances += made.x
	layers += made.y
	return 0

func _finish_upload(tile: Vector4i, node: Node3D) -> int:
	mask_kits(node, masks[tile])
	style_frames(node)
	node.visible = shown_tile(tile)
	KitLoad.when_in(ModelMeshes.under(node), _renew_tile.bind(tile, node.get_instance_id()))
	tiles_version += 1
	return 0

static func frame_holder_name(edge: String) -> String:
	return FRAME_HOLDER + edge.replace(":", "_").replace("|", "__")

func style_frames(node: Node3D) -> void:
	for part: Node in node.get_children():
		style_part(part)

func style_part(part: Node) -> void:
	if part.has_meta(FRAME_EDGE_META):
		style_frame_holder(part as Node3D)
	for child: Node in part.get_children():
		if child.has_meta(FRAME_EDGE_META):
			style_frame_holder(child as Node3D)

func style_frame_holder(holder: Node3D) -> void:
	var edge: String = str(holder.get_meta(FRAME_EDGE_META))
	var row: Dictionary = {}
	if catalogue != null:
		row = TypedRead.dict_of(WayRecords.sides(catalogue).get(edge, {}))
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue) if catalogue != null else null
	if policy != null and policy.frame_concealed(row):
		var rooms := PackedStringArray()
		if pieces != null and pieces.concealed_frames.has(edge) and pieces.concealed_frames[edge] is Array:
			rooms = PackedStringArray(pieces.concealed_frames[edge] as Array)
		if rooms.is_empty():
			InsideOnly.untag(holder)
			holder.visible = false
			return
		InsideOnly.tag(holder, rooms)
		holder.visible = InsideOnly.shows(holder, _room_now)
	else:
		InsideOnly.untag(holder)
		holder.visible = InsideOnly.shows(holder, _room_now)

func shared_facts() -> Dictionary:
	if not _facts.is_read_only():
		_facts.make_read_only()
	return _facts

func _forget_fact(fact: String) -> void:
	if not _facts.has(fact):
		return
	if _facts.is_read_only():
		_facts = _facts.duplicate()
	_facts.erase(fact)
	facts_gen += 1

func facts_stale(posed: Dictionary) -> bool:
	if int(posed.get("gen", facts_gen)) == facts_gen:
		return false
	var used: Dictionary = posed["facts"]
	for name: String in used:
		if not _facts.has(name) or _facts[name] != used[name]:
			return true
	return false

func learn(names: PackedStringArray) -> void:
	for fact: String in names:
		if _facts.has(fact):
			continue
		if _facts.is_read_only():
			_facts = _facts.duplicate()
		if fact.begins_with(FACT_TREE):
			_facts[fact] = {"height": NatureKit.height_of(fact.trim_prefix(FACT_TREE))}
		else:
			var shape: Mesh = mesh_of(fact)
			var base: String = base_of(fact)
			var own: bool = NatureKit.is_tree(base) or modelled(fact)
			var raw: Mesh = shape
			if NatureKit.is_tree(base):
				raw = TerrainDressing.mesh_for(base)
			elif modelled(fact):
				raw = model_mesh(fact)
			var buried: float = NatureKit.base_of(model_of(fact)) if modelled(fact) else 0.0
			var foot: float = shape.get_aabb().position.y if shape != null else 0.0
			var fit: Vector2 = fit_of(base, shape) if shape != null else Vector2.ONE
			if buried > 0.0:
				foot = buried
				fit.y = 1.0 / NatureKit.height_of(model_of(fact))
			var natural: bool = PlantColours.natural_mesh(raw)
			var baked_leaf: bool = not own and base in LEAF_PLANTS and not natural
			_facts[fact] = {"shape": shape != null, "foot": foot, "fit": fit, "own": own,
				"palette": shape != null and DialRanks.palette_drawn(shape, null), "plant": baked_leaf or natural,
				"baked_leaf": baked_leaf}
			if base == "lintel" and shape != null:
				_facts[fact]["fit_z"] = 1.0 / maxf(shape.get_aabb().size.z, 0.001)

static func region_in(regions: PackedStringArray, edge: int) -> String:
	return regions[edge] if edge >= 0 and edge < regions.size() else ""

static func room_of_edge(known: RoomTable, key: String, first: String, second: String) -> String:
	for half: String in SidePieces.way_key(key).split("|"):
		for part: String in half.split(":"):
			if known.has(part):
				return part
	for room: String in [first, second]:
		if known.has(room):
			return room
	return ""

func region_leans() -> Dictionary:
	var leans: Dictionary = {"regions": PackedStringArray(), "tints": {}}
	var window: MapWindow = attached
	if pieces == null or catalogue == null or window == null or window.overlay == null:
		return leans
	var regions := PackedStringArray()
	var tints: Dictionary = {}
	var by_room: Dictionary[String, String] = {}
	var by_region: Dictionary[String, String] = {}
	var named: Dictionary[String, String] = {}
	var patches: Dictionary = {}
	var all: Dictionary = window.overlay.regions()
	regions.resize(pieces.room_a.size())
	for at: int in pieces.room_a.size():
		var room: String = room_of_edge(catalogue.room_table, pieces.edges[at], pieces.room_a[at], pieces.room_b[at])
		if room.is_empty():
			continue
		if not by_room.has(room):
			var region: String = window.overlay.region_of(catalogue, room)
			if not by_region.has(region):
				var patch: Dictionary = all.get(region, {})
				var sameness: String = RegionTint.sameness(patch, region)
				if not sameness.is_empty() and not named.has(sameness):
					named[sameness] = region
					patches[region] = patch
					tints[region] = RegionTint.factor(patch, region)
				by_region[region] = named.get(sameness, "")
			by_room[room] = by_region[region]
		regions[at] = by_room[room]
	region_patches = patches
	leans["regions"] = regions
	tints.make_read_only()
	leans["tints"] = tints
	return leans

static func pose_chunk(decoded: Dictionary, table: SidePieces, facts: Dictionary, dial: Dictionary) -> Dictionary:
	var regions: PackedStringArray = decoded.get("regions", PackedStringArray())
	var tints: Dictionary = decoded.get("tints", {})
	var names: PackedStringArray = decoded["names"]
	var edge_names: PackedStringArray = decoded["edges"]
	var game_edges: PackedInt32Array = decoded["game_edges"]
	var drawn_names: PackedStringArray = decoded["drawn"]
	var across: PackedVector3Array = decoded["across"]
	var rows: PackedByteArray = decoded["rows"]
	var poses: Dictionary = {}
	var colours: Dictionary = {}
	var customs: Dictionary = {}
	var edges: Dictionary = {}
	var frame_edges: Dictionary[String, String] = {}
	var used: Dictionary = {}
	for n: int in int(decoded["count"]):
		var one: Dictionary = SideChunks.row(rows, n)
		var mesh_name: String = names[int(one["mesh"])]
		var drawn: String = drawn_names[n]
		used[drawn] = facts.get(drawn, {})
		var flags: int = one["flags"]
		var local: Vector3 = one["position"]
		var colour: Color = one["rgb"]
		var basis: Basis
		var fact: Dictionary = facts.get(drawn, {})
		var edge: int = one["edge"]
		if flags & SideChunks.TREE_ROW:
			mesh_name = drawn
			var tree: Dictionary = facts.get(FACT_TREE + drawn, {})
			used[FACT_TREE + drawn] = tree
			if tree.is_empty() or not facts.has(drawn):
				continue
			var rise: float = float(one["h"]) / maxf(float(tree["height"]), 0.001)
			basis = Basis(Vector3.UP, float(one["yaw"])).scaled(Vector3(rise, rise, rise))
			local.y -= ForestBand.SINK
		else:
			var layer: Dictionary = facts.get(drawn, {})
			if layer.is_empty() or not bool(layer["shape"]):
				continue
			var posed: Transform3D = piece_pose(mesh_name, drawn, float(one["w"]), float(one["h"]), float(one["yaw"]), local, layer)
			basis = posed.basis
			local = posed.origin
			if mesh_name == "limb":
				colour /= LIMB_BARK_MEAN
			elif not bool(layer["own"]) and mesh_name in UNDERGROWTH:
				colour = lifted_colour(colour)
		if bool(fact.get("baked_leaf", false)):
			colour = PlantColours.calmed(colour)
		var closes: bool = bool(flags & SideChunks.CLOSES) and (mesh_name in SMALL or mesh_name in LEAFY)
		var pose := Transform3D(basis, local)
		var region: String = region_in(regions, edge)
		var standing: String = drawn
		if not region.is_empty() and bool(fact.get("plant", false)):
			if bool(fact.get("own", false)):
				standing = drawn + REGION + region
			else:
				colour *= tints.get(region, Color.WHITE) as Color
		var role: String = names[int(one["role"])]
		var custom: Color = SideDial.custom_of(dial, mesh_name, role, pose, float(one["land"]), across[edge], float(one["nearest"]))
		var key: String = standing + CLOSING if closes else standing
		if table != null and role in WAY_FRAME_ROLES:
			var edge_key: String = str(edge_names[edge])
			if table.concealed_frames.has(edge_key):
				key = standing + WAY_FRAME + str(edge) + (CLOSING if closes else "")
				frame_edges[key] = edge_key
		if not poses.has(key):
			poses[key] = []
			colours[key] = []
			customs[key] = []
			edges[key] = []
		(poses[key] as Array).append(pose)
		(colours[key] as Array).append(colour)
		(customs[key] as Array).append(custom)
		(edges[key] as Array).append(edge)
	var made: Dictionary = {}
	for key: String in poses:
		var plain: String = str(key.get_slice(WAY_FRAME, 0))
		made[key] = layer_of(key, poses[key] as Array, colours[key] as Array, customs[key] as Array, PackedInt32Array(edges[key]),
			facts.get(plain.trim_suffix(CLOSING).get_slice(REGION, 0), {}) as Dictionary)
		if frame_edges.has(key):
			made[key]["frame_edge"] = frame_edges[key]
	var banks: Array = []
	for bank: Dictionary in decoded["banks"] as Array:
		var indices: PackedInt32Array = bank["indices"]
		if indices.is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		var vertices: PackedFloat32Array = bank["vertices"]
		arrays[Mesh.ARRAY_VERTEX] = vertices.to_byte_array().to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = (bank["normals"] as PackedFloat32Array).to_byte_array().to_vector3_array()
		arrays[Mesh.ARRAY_COLOR] = (bank["colours"] as PackedFloat32Array).to_byte_array().to_color_array()
		arrays[Mesh.ARRAY_INDEX] = indices
		banks.append([int(bank["edge"]), arrays, int(bank["own"]), vertices.size() * 4 * 10 / 3 + indices.size() * 4])
	var roles: Dictionary[int, int] = {}
	var kits: Array = []
	var kit_at: Dictionary[String, int] = {}
	for kit: Dictionary in decoded["kits"] as Array:
		var local_edge: int = kit["edge"]
		var game_roles := PackedInt32Array()
		for role: int in kit["roles"] as PackedInt32Array:
			if not roles.has(role):
				roles[role] = table.roles.find(names[role])
			game_roles.append(roles[role])
		var mesh_name: String = names[int(kit["mesh"])]
		var group: String = "%d|%s|%d|%d" % [local_edge, mesh_name, int(kit["look"]), int(kit["tone"])]
		if kit_at.has(group):
			var held: Array = kits[kit_at[group]]
			held[6] = (held[6] as PackedFloat32Array) + (kit["poses"] as PackedFloat32Array)
			held[7] = (held[7] as PackedInt32Array) + game_roles
			continue
		kit_at[group] = kits.size()
		kits.append([edge_names[local_edge], local_edge, game_edges[local_edge], mesh_name, int(kit["look"]), int(kit["tone"]),
			kit["poses"], game_roles])
	for kit: Array in kits:
		var list: Array = SideKitDraw.poses_of(kit[6])
		kit.append(FarLevels.bias_of(list))
		kit.append(FarLevels.plan_of(list))
	var lines: Dictionary = {}
	for line: Dictionary in decoded["lines"] as Array:
		lines[edge_names[int(line["edge"])]] = [line["sum"], int(line["count"]), line["z"], line["x"], float(line["lo"]), float(line["hi"])]
	return {"layers": made, "banks": banks, "kits": kits, "lines": lines, "edges": game_edges, "facts": used}

static func piece_pose(mesh_name: String, drawn: String, w: float, h: float, yaw: float, local: Vector3, layer: Dictionary) -> Transform3D:
	var fit: Vector2 = layer["fit"]
	var wide: float = w * fit.x
	var high: float = h * fit.y
	if not low_tone(drawn).is_empty():
		high = minf(wide, high)
	var depth_fit: float = float(layer.get("fit_z", fit.x)) if mesh_name == "lintel" else fit.x
	var basis: Basis = Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(wide, high, deep_of(mesh_name, drawn, wide, depth_fit)))
	if bool(layer["own"]):
		local.y -= float(layer["foot"]) * high
	return Transform3D(basis, local)

func course_stones(stones: Array) -> Node3D:
	var poses: Dictionary = {}
	var owns: Dictionary = {}
	var colours: Dictionary = {}
	var box := AABB()
	var first: bool = true
	for stone: Variant in stones:
		if not stone is Array or (stone as Array).size() < 9:
			continue
		var row: Array = stone
		var mesh_name: String = str(row[0])
		var drawn: String = drawn_of(mesh_name, int(row[1]), float(row[5]))
		learn(PackedStringArray([drawn]))
		var layer: Dictionary = _facts.get(drawn, {})
		if layer.is_empty() or not bool(layer["shape"]):
			continue
		var pose: Transform3D = piece_pose(mesh_name, drawn, float(row[5]), float(row[6]), float(row[7]),
				Vector3(float(row[2]), float(row[3]), -float(row[4])), layer)
		var mesh: Mesh = mesh_of(shape_of(drawn))
		if mesh == null:
			continue
		var placed: AABB = pose * mesh.get_aabb()
		box = placed if first else box.merge(placed)
		first = false
		if not poses.has(drawn):
			poses[drawn] = []
			colours[drawn] = []
			owns[drawn] = bool(layer["own"])
		(poses[drawn] as Array).append(pose)
		(colours[drawn] as Array).append(Color.html(str(row[8])))
	if poses.is_empty():
		return null
	var node := Node3D.new()
	for drawn: String in poses:
		var own: bool = owns[drawn]
		var mesh: Mesh = mesh_of(shape_of(drawn))
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = not own
		multi.mesh = mesh
		multi.instance_count = (poses[drawn] as Array).size()
		var placed: Array = poses[drawn]
		var tints: Array = colours[drawn]
		var reach := AABB()
		for i: int in multi.instance_count:
			multi.set_instance_transform(i, placed[i] as Transform3D)
			reach = (placed[i] as Transform3D) * mesh.get_aabb() if i == 0 else reach.merge((placed[i] as Transform3D) * mesh.get_aabb())
			if not own:
				multi.set_instance_color(i, tints[i] as Color)
		var layer: MultiMeshInstance3D = DrawReach.batch(multi, FarLevels.bias_of(placed))
		layer.name = "Side_" + drawn.replace(VARIANT, "_v")
		var look: Material = layer_material(drawn, mesh, own, false)
		if look != null:
			layer.material_override = look
		layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		layer.custom_aabb = reach
		node.add_child(layer)
	node.set_meta(&"box", box)
	return node

static func layer_of(key: String, list: Array, colours: Array, customs: Array, edges: PackedInt32Array, fact: Dictionary) -> Dictionary:
	var mesh_name: String = base_of(key)
	var own: bool = bool(fact.get("own", false))
	var dialled: bool = customs.any(func(custom: Color) -> bool: return custom.g >= 0.5) and not (mesh_name in CANOPY_PIECES) \
		and (not own or bool(fact.get("palette", false)))
	var parts: Dictionary = {}
	var cells: Dictionary[Vector2i, Array] = FarLevels.cells_of(list.map(func(pose: Transform3D) -> Vector3: return pose.origin), PART, PARTS)
	for part: Vector2i in cells:
		var chosen: Array = cells[part]
		var stride: int = 12 + (0 if own else 4) + (4 if dialled else 0)
		var rows := PackedFloat32Array()
		rows.resize(chosen.size() * stride)
		var poses: Array = []
		var part_edges := PackedInt32Array()
		var at: int = 0
		for k: int in chosen:
			var pose: Transform3D = list[k]
			poses.append(pose)
			part_edges.append(edges[k])
			var b: Basis = pose.basis
			rows[at] = b.x.x; rows[at + 1] = b.y.x; rows[at + 2] = b.z.x; rows[at + 3] = pose.origin.x
			rows[at + 4] = b.x.y; rows[at + 5] = b.y.y; rows[at + 6] = b.z.y; rows[at + 7] = pose.origin.y
			rows[at + 8] = b.x.z; rows[at + 9] = b.y.z; rows[at + 10] = b.z.z; rows[at + 11] = pose.origin.z
			at += 12
			if not own:
				var colour: Color = colours[k]
				rows[at] = colour.r; rows[at + 1] = colour.g; rows[at + 2] = colour.b; rows[at + 3] = colour.a
				at += 4
			if dialled:
				var custom: Color = customs[k]
				rows[at] = custom.r; rows[at + 1] = custom.g; rows[at + 2] = custom.b; rows[at + 3] = custom.a
				at += 4
		parts[part] = [rows, chosen.size(), FarLevels.bias_of(poses), FarLevels.plan_of(poses), part_edges]
	return {"own": own, "dialled": dialled, "count": list.size(), "parts": parts}

static func ranged(key: String) -> bool:
	return base_of(key) in SMALL and not key.ends_with(CLOSING)

static func base_of(key: String) -> String:
	return key.trim_suffix(CLOSING).get_slice(WAY_FRAME, 0).get_slice(REGION, 0).get_slice(VARIANT, 0)

static func drawn_of(mesh_name: String, variant: int, span: float = 0.0) -> String:
	if mesh_name == "limb" and span > 0.0 and span < 12.0:
		return mesh_name + VARIANT + "1"
	return mesh_name + VARIANT + str(variant) if models_of(mesh_name).size() > 1 else mesh_name

func material() -> Material:
	if _material == null:
		_material = plain()
	return _material

static func plain() -> Material:
	return MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.MATTE)

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for mesh_name: String in ["crown", "limb"] + KIND_OF.keys():
		var mesh: Mesh = piece_mesh(mesh_name)
		if mesh == null:
			continue
		var looks: Array[Material] = [SideDial.material(), plain()]
		if mesh_name in CANOPY_PIECES:
			looks = [Palette.foliage(Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE))]
		for look: Material in looks:
			var piece := MeshInstance3D.new()
			piece.mesh = mesh
			piece.material_override = look
			drawn.append({"piece": piece})
	return drawn

func canopy_material(shape: Mesh) -> Material:
	if shape == null:
		return material()
	if not shape.has_meta(&"side_canopy_material"):
		var leaf := shape.surface_get_material(0) as StandardMaterial3D if shape.get_surface_count() > 0 else null
		var source: StandardMaterial3D = null
		if leaf != null and leaf.albedo_texture != null:
			source = leaf.duplicate() as StandardMaterial3D
			source.albedo_color = Color.WHITE
		var look: Array = Palette.own_look(source)
		shape.set_meta(&"side_canopy_material", Palette.foliage(Palette.shade(source, look[0], float(look[1]), 0.0, Palette.DETAIL_NONE)))
	return shape.get_meta(&"side_canopy_material")

func mesh_of(mesh_name: String) -> Mesh:
	return ModelMeshes.keep(_meshes, mesh_name, piece_mesh.bind(mesh_name, region_patches), _forget_fact)

static func piece_mesh(key: String, patches: Dictionary = {}) -> Mesh:
	var named: String = key.trim_suffix(CLOSING)
	var mesh_name: String = named.get_slice(REGION, 0)
	var region: String = named.get_slice(REGION, 1) if named.contains(REGION) else ""
	var patch: Dictionary = patches.get(region, {})
	var made: Mesh = null
	if mesh_name == BankMesh.MESH:
		made = null
	elif NatureKit.is_tree(mesh_name):
		made = tree_mesh(mesh_name, region, patch)
	elif modelled(mesh_name):
		made = model_mesh(mesh_name)
		var surface_kind: String = str(NatureKit.entry_of(model_of(mesh_name)).get("material", ""))
		if made != null and not surface_kind.is_empty():
			made = house_dressed(made, surface_kind)
		elif made != null and base_of(mesh_name) in LEAFY:
			made = leaves(made, key.ends_with(CLOSING), region, patch)
		elif made != null and (SideDial.lines(base_of(mesh_name), "core") or not low_tone(mesh_name).is_empty() \
				or PlantColours.natural_mesh(made)):
			made = in_palette(made, low_tone(mesh_name), region, patch)
	elif mesh_name == "crown":
		made = TreeLeaves.crown(0)
	elif base_of(mesh_name) == "limb":
		made = limb(LIMB_SHORT if variant_in(mesh_name) == 1 else LIMB_LONG)
	elif KIND_OF.has(mesh_name):
		var kind: String = KIND_OF[mesh_name]
		made = StandIns.mesh(kind, 0) if not kind.is_empty() else box()
	return made

static func part_node(node: Node3D, part: Vector2i) -> Node3D:
	var name: String = "Part_%d_%d" % [part.x, part.y]
	var found: Node3D = node.get_node_or_null(name)
	if found == null:
		found = Node3D.new()
		found.name = name
		node.add_child(found)
	return found

static func modelled(key: String) -> bool:
	return not model_of(key).is_empty() and NatureKit.has(model_of(key))

static func model_of(key: String) -> String:
	var models: Array = models_of(base_of(key))
	var at: int = variant_in(key)
	var named: String = str(models[at]) if at < models.size() else ""
	return named

static func stand_in_rooms(map: MapCatalogue, overlay: MapOverlay) -> Dictionary[String, bool]:
	var rooms: Dictionary[String, bool] = {}
	if map == null or map.layout == null or overlay == null:
		return rooms
	var icons: Array = TypedRead.arr(TypedRead.dict_of(STAND_INS.data), "near_found_icons")
	var places: Dictionary = TypedRead.dict(overlay.found, "spaces")
	var near: Dictionary[StringName, bool] = {}
	for place: String in places:
		if TypedRead.text(TypedRead.dict(places, place), "icon") in icons:
			near[StringName(place)] = true
	var frame_of: Dictionary = map.layout.frames.frame_of
	for id: String in frame_of:
		var space: StringName = frame_of[id]
		if not near.has(space):
			continue
		rooms[id] = true
		for direction: String in map.room_table.exits(id):
			if KnownWays.secret_of(map, id, direction):
				continue
			for other: String in map.room_table.leads(id, direction):
				rooms[other] = true
	for space: StringName in near:
		var front: String = str(map.layout.front_way(space).get("room", ""))
		if not front.is_empty():
			rooms[front] = true
	return rooms

static func stand_in_of(drawn: String, key: String, rooms: Dictionary) -> String:
	var mesh_name: String = base_of(drawn)
	var models: Array = models_of(mesh_name)
	var at: int = variant_in(drawn)
	var swaps: Dictionary = TypedRead.dict(TypedRead.dict_of(STAND_INS.data), "stand_ins")
	if at >= models.size() or not swaps.has(models[at]):
		return drawn
	for part: String in key.get_slice("#", 0).replace("|", ":").replace("/", ":").split(":"):
		if rooms.has(part):
			return drawn_of(mesh_name, models.find(swaps[models[at]]))
	return drawn

static func model_mesh(key: String) -> Mesh:
	return NatureMeshes.mesh(model_of(key), bool(family(base_of(key)).get("reduced", false)))

static func variant_in(key: String) -> int:
	var drawn: String = key.trim_suffix(CLOSING).get_slice(REGION, 0)
	return int(drawn.get_slice(VARIANT, 1)) if drawn.contains(VARIANT) else 0

static func family(mesh_name: String) -> Dictionary:
	return ((FAMILIES.data as Dictionary).get("families", {}) as Dictionary).get(mesh_name, {}) as Dictionary

static func linear(mesh_name: String) -> bool:
	return bool(family(mesh_name).get("linear", false))

static func models_of(mesh_name: String) -> Array:
	for pair: String in OS.get_environment(MODEL_TRIAL_ENV).split(",", false):
		if pair.get_slice("=", 0) == mesh_name:
			return [pair.get_slice("=", 1)]
	return family(mesh_name).get("models", []) as Array

static func deep_of(mesh_name: String, drawn: String, across: float, depth_fit: float) -> float:
	if mesh_name == "limb":
		return 1.0
	var deep: float = float(THIN.get(mesh_name, 0.0)) * depth_fit
	if low_tone(drawn).is_empty() and DEEPER.has(mesh_name):
		deep = across * float(DEEPER[mesh_name])
	return deep if deep > 0.0 else across

static func house_dressed(source: Mesh, kind: String) -> Mesh:
	var copy: Mesh = GpuReadback.copy(source)
	var look: Material = HouseScans.shared_for(kind)
	for surface: int in range(copy.get_surface_count()):
		copy.surface_set_material(surface, look)
	return copy

static func low_tone(drawn: String) -> Array:
	var looks: Dictionary = LOW_LOOK.get(base_of(drawn), {})
	var at: int = variant_in(drawn)
	return [looks[at]] if looks.has(at) else []

static func fit_of(mesh_name: String, shape: Mesh) -> Vector2:
	if mesh_name == "limb":
		return Vector2(1.0 / shape.get_aabb().size.x, 1.0 / THIN[mesh_name])
	var facts: Dictionary = (shape as StandInMesh.Shape).facts if shape is StandInMesh.Shape else {}
	if facts.is_empty():
		var box: AABB = shape.get_aabb() if shape != null else AABB(Vector3.ZERO, Vector3.ONE)
		var long: float = box.size.x if linear(mesh_name) else maxf(box.size.x, box.size.z)
		return Vector2(1.0 / maxf(long, 0.001), 1.0 / maxf(box.size.y, 0.001))
	var length: float = (facts["extent"] as Vector3).x if linear(mesh_name) else 2.0 * float(facts["radius"])
	return Vector2(1.0 / maxf(length, 0.001), 1.0 / maxf(float(facts["height"]), 0.001))

static func leaves(source: Mesh, closes: bool = false, region: String = "", patch: Dictionary = {}) -> Mesh:
	var copy: Mesh = GpuReadback.copy(source)
	for surface: int in range(copy.get_surface_count()):
		var own: Material = source.surface_get_material(surface)
		if own is StandardMaterial3D:
			copy.surface_set_material(surface, Palette.crowned(Palette.foliage(RegionTint.shade_for(own as StandardMaterial3D, patch, region), closes), source, surface))
		elif own is ShaderMaterial:
			copy.surface_set_material(surface, Palette.crowned(Palette.foliage(own as ShaderMaterial, closes), source, surface))
	return copy

static func shape_of(key: String) -> String:
	if key.contains(WAY_FRAME):
		var plain: String = str(key.get_slice(WAY_FRAME, 0))
		if base_of(key) in LEAFY:
			return plain + (CLOSING if key.ends_with(CLOSING) else "")
		return plain
	return key if base_of(key) in LEAFY else key.trim_suffix(CLOSING)

static func in_palette(source: Mesh, tone: Array = [], region: String = "", patch: Dictionary = {}) -> Mesh:
	var copy: Mesh = GpuReadback.copy(source)
	for surface: int in range(copy.get_surface_count()):
		var own: Material = source.surface_get_material(surface)
		if own is StandardMaterial3D:
			if tone.is_empty() and not region.is_empty() and PlantColours.natural(own as StandardMaterial3D):
				copy.surface_set_material(surface, RegionTint.shade_for(own as StandardMaterial3D, patch, region))
				continue
			var look: Array = [tone[0], LOW_SATURATION] if not tone.is_empty() else Palette.own_look(own as StandardMaterial3D)
			copy.surface_set_material(surface, Palette.shade(own as StandardMaterial3D, PlantColours.lean(own as StandardMaterial3D, look[0], RegionTint.of(region)), float(look[1])))
		elif own != null:
			copy.surface_set_material(surface, own)
	return copy

static func tree_mesh(kind: String, region: String = "", patch: Dictionary = {}) -> Mesh:
	return leaves(TerrainDressing.mesh_for(kind), false, region, patch)

static func tree_of(x: float, y: float) -> String:
	var n: int = int(floor(x * 8.0)) * 73856093 ^ int(floor(y * 8.0)) * 19349663
	return TREES[posmod(n ^ (n >> 13), TREES.size())]

static func lifted_colour(colour: Color) -> Color:
	return Color.from_hsv(colour.h, minf(colour.s, UNDERGROWTH_SATURATION), maxf(colour.v, UNDERGROWTH_VALUE), colour.a)

static func limb(model: Resource) -> ArrayMesh:
	var arrays := Array()
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = model.get_meta(&"points")
	arrays[Mesh.ARRAY_NORMAL] = model.get_meta(&"normals")
	arrays[Mesh.ARRAY_TEX_UV] = model.get_meta(&"uv")
	arrays[Mesh.ARRAY_INDEX] = model.get_meta(&"near")
	var keys := NatureMeshes.lod_keys(THIN["limb"], LIMB_PIXELS.size(), LIMB_PIXELS)
	var levels: Dictionary[float, PackedInt32Array] = {}
	levels[keys[0]] = model.get_meta(&"middle")
	levels[keys[1]] = model.get_meta(&"far")
	var bark := LIMB_MATERIAL.duplicate() as StandardMaterial3D
	bark.albedo_texture = HouseScans.BOARDS["oak_bark"]
	var made := ArrayMesh.new()
	GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
	made.surface_set_material(0, bark)
	return made

static func box() -> Mesh:
	var shape := BoxMesh.new()
	return lifted(shape)

static func lifted(shape: PrimitiveMesh) -> Mesh:
	var arrays: Array = GpuReadback.arrays(shape, 0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in range(vertices.size()):
		vertices[i].y += 0.5
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var made := ArrayMesh.new()
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
