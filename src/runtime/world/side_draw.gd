class_name SideDraw
extends WindowHook

const KIND_OF: Dictionary[String, String] = {
	"rock": "rock", "stone": "rock", "rubble": "rock", "log": "log", "wall": "wall", "fence": "fence_post_rail", "mound": "mound",
	"tuft": "mound", "reed": "reed", "snow": "snow", "ice": "ice", "tree": "", "post": "", "lintel": "", "step": "", "cobble": "",
	"mouth": "", "scree": "rock", "thicket": "mound", "lip_crag": "rock", "crown": "", "limb": "", "block": "",
	"wall_broken": "wall", "fence_fallen": "fence_post_rail", "ruin_run": "wall", "ruin_breach": "wall", "ruin_run_numenorean": "wall",
}
const MODEL_OF: Dictionary[String, Array] = {
	"lip_crag": ["urgent_crest_overhang_crag"], "thicket": ["m1121_thicket_dense", "m1121_thicket_open"],
	"step": ["urgent_trail_step_module"],
	"tuft": ["m1121_tussock"], "log": ["m1121_log_fallen"],
	"rock": ["m1121_boulder", "m1121_rock_angular", "m1121_rock_slab"], "stone": ["m1121_stones"], "rubble": ["m1121_stones"],
	"scree": ["m1121_scree"],
	"ice": ["mapedit_ice_mound", "mapedit_ice_mound"],
	"fence": ["m1121_fence_split_rail", "m1121_fence_split_rail", "m1121_fence_split_rail", "m1121_fence_wattle"],
	"wall_broken": ["desolation_models_dry_stone_field_wall_broken"], "fence_fallen": ["desolation_models_post_rail_fence_fallen"],
	"ruin_run": ["desolation_models_ruin_wall_mannish_run"], "ruin_breach": ["desolation_models_ruin_wall_mannish_breach"],
	"ruin_run_numenorean": ["desolation_models_ruin_wall_numenorean_run"],
	"wall": ["urgent_town_wall_stone_module"],
}
const CLOSED_MODEL: Dictionary[String, int] = {"thicket": 0}
const VARIANT: String = "#"
const MODEL_TRIAL_ENV: String = "INDEMMA_SIDE_MODELS"
const LEAFY: PackedStringArray = ["thicket"]
const TREES: Array[String] = ["tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d",
	"tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d",
	"tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d", "tree_pine", "tree_pine_b", "tree_pine_c", "tree_pine"]
const UNDERGROWTH: PackedStringArray = ["tuft", "thicket"]
const UNDERGROWTH_VALUE: float = 0.46
const UNDERGROWTH_SATURATION: float = 0.32
const LINEAR: PackedStringArray = ["wall", "fence", "log", "limb", "wall_broken", "fence_fallen", "ruin_run", "ruin_breach", "ruin_run_numenorean"]
const THIN: Dictionary[String, float] = {"lintel": 0.35, "limb": 0.38}
const CANOPY_PIECES: PackedStringArray = ["crown", "limb"]
const DEEPER: Dictionary[String, float] = {"ruin_run": 1.6, "ruin_breach": 1.6, "ruin_run_numenorean": 1.4, "ice": 0.6}
const LOW_LOOK: Dictionary[String, Dictionary] = {"ice": {1: Color(0.5, 0.56, 0.64)}}
const LOW_SATURATION: float = 0.65
const SMALL: PackedStringArray = ["stone", "tuft", "rubble", "step", "cobble", "scree"]
const PARTS: int = 4
const PART: float = SidePieces.TILE / PARTS
const CLOSING: String = ":closes"
const TILES_PER_FRAME: int = 2
const KEEP_MARGIN: float = 64.0
const FACT_TREE: String = "tree:"
const TAKEN_A_FRAME: int = 2
const ASKED_PER_TILE: int = 3

var shown: bool = true
var detail: String = ""
var pieces: SidePieces = null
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
var _shown: Dictionary[Vector4i, PackedInt32Array] = {}
var _frame: int = 0
var _storeys: Array[int] = [0]
var _source: Object = null
var _origin := Vector3i(1 << 30, 0, 0)
var _meshes: Dictionary[String, Mesh] = {}
var _facts: Dictionary = {}
var _files: Dictionary[String, Dictionary] = {}
var _dial: Dictionary = {}
var _dial_source: Dictionary = {}
var async: bool = false
var _jobs := JobQueue.new()
var _ready_tiles: Dictionary[Vector4i, Dictionary] = {}
var _delivery_until: int = -1
var _asked: Dictionary[Vector4i, StringName] = {}
var _rebuild: Dictionary[Vector4i, bool] = {}
var _kits := SideKitDraw.new()
var _shell := CaveShellDraw.new()
var _trees_seen: String = "-"
var _looks: Dictionary = {}
var _material: Material = null

func _init() -> void:
	name = "SideDraw"
	add_child(_shell)

func attach(to: MapWindow) -> void:
	super.attach(to)
	to.cache.released.connect(on_released)

func _exit_tree() -> void:
	forget_asked()
	_jobs.drain(false)

func on_released(frame: StringName, _storey: int) -> void:
	_shell.forget(str(frame))
	var at: int = pieces.frames.find(str(frame)) if pieces != null else -1
	if at <= 0:
		return
	for key: Vector4i in built.keys():
		if key.x == at:
			free_tile(key)

func _process(_delta: float) -> void:
	FrameBudget.begin(&"side_draw")
	var window: MapWindow = attached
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
		visible = shown and window.details_shown
		if not visible or pieces == null:
			_near_since = -1
		if visible and pieces != null:
			FrameBudget.begin(&"side_draw.place")
			follow_frame(pieces.frames.find(str(window.active_frame)), window.storeys_drawn())
			follow_origin(window.origin)
			FrameBudget.end(&"side_draw.place")
			FrameBudget.begin(&"side_draw.shell")
			pieces.use_shells(TileStore.of(window.catalogue))
			var here: Vector3 = window.center(window.current) if window.catalogue.rooms.has(window.current) else Vector3.ZERO
			_shell.follow(pieces.shells(), str(window.active_frame), window.storeys_drawn(), window.origin, here, window)
			_shell.cut_holes(window.views, window.to_global(here))
			_shell.follow_cells(window.catalogue)
			if window.catalogue.rooms.has(window.current):
				_shell.clear_to(window.to_global(here) + Vector3.UP)
			FrameBudget.end(&"side_draw.shell")
			FrameBudget.begin(&"side_draw.follow")
			follow_discovery()
			follow_body(window.current)
			follow_inside(window.inside_room())
			FrameBudget.end(&"side_draw.follow")
			var centre := Vector2(here.x + _origin.x * Grid.SIZE, -here.z + _origin.y * Grid.SIZE)
			stream_near(centre, window.budget)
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
			var key: Array = fade_key(camera, fade.last_focus if camera != null else Vector3.ZERO, window.transparent_walls, here, window.current)
			if key != _fade_key:
				_fade_key = key
				if camera != null:
					if SideKitDraw.fade(built, camera, fade.last_focus, window.transparent_walls, fade.kit_faded_rooms, window.catalogue.layout):
						fade.kit_walls_changed()
				if window.catalogue.rooms.has(window.current):
					SideKitDraw.fade_over(built, window.to_global(here))
			FrameBudget.end(&"side_draw.fade")
	FrameBudget.end(&"side_draw")

var _fade_key: Array = []
var _tiles_version: int = 0

func fade_key(camera: Camera3D, focus: Vector3, transparent: bool, here: Vector3, room: String) -> Array:
	var lens: Array = [camera.global_transform, camera.projection, camera.size, camera.fov] if camera != null else []
	return [lens, focus, transparent, here, room, _frame, _storeys, _origin, _tiles_version]

func follow_frame(frame: int, storeys: Array[int]) -> void:
	if frame == _frame and storeys == _storeys:
		return
	_near_pending = true
	_near_since = -1
	_last_near_ms = -1
	_frame = frame
	_storeys = storeys.duplicate()
	for key: Vector4i in built:
		built[key].visible = key.x == _frame and key.y in _storeys

func follow_origin(origin: Vector3i) -> void:
	if origin == _origin:
		return
	_origin = origin
	for tile: Vector4i in built:
		built[tile].position = tile_position(tile)

static func key_of(tile: Vector2i, frame: int = 0, storey: int = 0) -> Vector4i:
	return Vector4i(frame, storey, tile.x, tile.y)

func span_of(key: Vector4i) -> Vector2i:
	return span_in(pieces, key)

static func span_in(table: SidePieces, key: Vector4i) -> Vector2i:
	if key.x == 0 and key.y == 0:
		return table.tiles.get(Vector2i(key.z, key.w), Vector2i.ZERO)
	return table.frame_tiles.get(key, Vector2i.ZERO)

func follow_trees() -> void:
	var kit: String = str(GraphicsSettings.room_build()["trees"])
	var trees: String = kit + "|" + OS.get_environment(NatureKit.TREE_TRIAL_ENV)
	trees += "|" + OS.get_environment(MODEL_TRIAL_ENV)
	if trees == _trees_seen:
		return
	NatureMeshes.follow_kit(kit)
	_trees_seen = trees
	_looks = NatureKit.trial_looks().duplicate(true)
	_looks.make_read_only()
	_reset_models()

func _reset_models() -> void:
	clear()
	_meshes.clear()
	_facts = {}
	_files = {}

func take_pieces(wanted: SidePieces) -> void:
	if is_same(wanted, pieces):
		return
	_reset_models()
	pieces = wanted
	_kits.use(wanted)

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
		forget_asked()
		rebuild_tiles(built.keys())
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
		forget_asked()
		rebuild_tiles(built.keys())
		return
	var affected: Dictionary[Vector4i, bool] = {}
	for room: String in rooms:
		for tile: Vector4i in pieces.tiles_of_room(room):
			if built.has(tile) or _asked.has(tile):
				affected[tile] = true
	rebuild_tiles(affected.keys())

func _renew_tile(tile: Vector4i, id: int) -> void:
	var node: Node3D = built.get(tile)
	if node != null and node.get_instance_id() == id:
		rebuild_tiles([tile])

func rebuild_tiles(tiles: Array) -> void:
	if async:
		for tile: Vector4i in tiles:
			if _asked.has(tile):
				_jobs.bump(_asked[tile])
				_asked.erase(tile)
				_ready_tiles.erase(tile)
				_near_pending = true
			if built.has(tile):
				_rebuild[tile] = true
				if attached == null or not attached.budget.pacing.online:
					ask_tile(tile)
		return
	for tile: Vector4i in tiles:
		if built.has(tile):
			free_tile(tile)
			build_tile(tile)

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
			if built.has(tile) or _asked.has(tile):
				affected[tile] = true
	rebuild_tiles(affected.keys())

func follow_inside(room: String) -> void:
	if is_inside_tree():
		InsideOnly.follow(get_tree(), room)
	if room == _kits.here:
		return
	_kits.here = room
	SideKitDraw.follow_inside(built, room)

func shows(edge: int) -> bool:
	return pieces.closed[edge] == 1 and pieces.lit(edge, catalogue) and pieces.drawn_with(edge, catalogue, _body)

func shown_records(tile: Vector4i) -> PackedInt32Array:
	var span: Vector2i = span_of(tile)
	var records := PackedInt32Array()
	var stops: PackedInt32Array = pieces.edge_ends.get(span.x, PackedInt32Array())
	var start: int = span.x
	var runs: int = span.y if stops.is_empty() else stops.size()
	for i: int in runs:
		var end: int = start + 1 if stops.is_empty() else span.x + stops[i]
		var edge: int = pieces.data.decode_u32(start * SidePieces.RECORD + 17)
		if shows(edge):
			for at: int in range(start, end):
				records.append(at)
		start = end
	return records

func shown_count(tile: Vector4i) -> int:
	return shown_records(tile).size()

func built_records(tile: Vector4i) -> PackedInt32Array:
	return _shown.get(tile, PackedInt32Array())

func clear() -> void:
	_near_since = -1
	_last_near_ms = -1
	forget_asked()
	_rebuild.clear()
	_policy = null
	_map_revision = -1
	_sight_revision = -1
	_seen.clear()
	_body = ""
	_body_key = "-"
	for tile: Vector4i in built.keys():
		free_tile(tile)

func tile_position(tile: Vector4i) -> Vector3:
	return Vector3(tile.z * SidePieces.TILE - _origin.x * Grid.SIZE, (tile.y - _origin.z) * Grid.LEVEL_HEIGHT, -(tile.w * SidePieces.TILE - _origin.y * Grid.SIZE))

func building() -> bool:
	return not _asked.is_empty() or not _rebuild.is_empty() or (visible and not waiting().is_empty())

func forget_asked() -> void:
	_near_pending = true
	for owner: StringName in _asked.values():
		_jobs.bump(owner)
	_asked.clear()
	_ready_tiles.clear()

func reach_now() -> float:
	return DrawReach.far_reach(detail, DrawReach.in_eyes())

var _near_pending: bool = true
var _near_since: int = -1
var _last_near_ms: int = -1
var _mesh_waits: int = 0

func stream_stats() -> Dictionary:
	return {"side_wait_ms": Time.get_ticks_msec() - _near_since if _near_since >= 0 else -1,
		"side_last_ms": _last_near_ms, "side_jobs": _asked.size(), "side_mesh_waits": _mesh_waits}

func stream_near(centre: Vector2, budget: FrameBudget) -> void:
	if _frame < 0:
		return
	var needed: bool = _near_pending or centre != _here or _reach != reach_now() or not _asked.is_empty() or not _rebuild.is_empty()
	if not needed:
		_near_since = -1
		if _jobs.pending() == 0:
			return
	if needed and _near_since < 0:
		_near_since = Time.get_ticks_msec()
	var left: int = budget.take(&"side_draw.near", MapWindow.PRIORITY_FILL if needed else -1)
	if left <= 0:
		return
	var started: int = Time.get_ticks_usec()
	build_near(centre, TILES_PER_FRAME, started + left)
	budget.spent(&"side_draw.near", Time.get_ticks_usec() - started)
	if _near_since >= 0 and not _near_pending and _asked.is_empty() and _rebuild.is_empty():
		_last_near_ms = Time.get_ticks_msec() - _near_since
		_near_since = -1

func build_near(here: Vector2, most: int, until: int = -1) -> void:
	var paced: bool = until >= 0
	_near_pending = true
	var reach: float = reach_now()
	var half: float = SidePieces.TILE * 0.5
	FrameBudget.begin(&"side_draw.free")
	for tile: Vector4i in built.keys():
		if tile.x == _frame and centre_of(tile).distance_to(here) > reach + half * 1.5 + KEEP_MARGIN:
			free_tile(tile)
	FrameBudget.end(&"side_draw.free")
	if _frame < 0:
		return
	_here = here
	_reach = reach
	poll_tiles(until)
	if paced:
		for tile: Vector4i in _rebuild:
			if Time.get_ticks_usec() >= until or _asked.size() >= most * ASKED_PER_TILE:
				return
			if not _asked.has(tile):
				ask_tile(tile)
		if Time.get_ticks_usec() >= until:
			return
	else:
		for tile: Vector4i in _rebuild:
			if not _asked.has(tile):
				ask_tile(tile)
	if not async:
		var near: Array[Vector4i] = waiting()
		_near_pending = near.size() > most
		near.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return centre_of(a).distance_to(here) < centre_of(b).distance_to(here))
		for k: int in range(mini(most, near.size())):
			if paced and Time.get_ticks_usec() >= until:
				_near_pending = true
				return
			build_tile(near[k])
		return
	var missing: Array[Vector4i] = []
	for tile: Vector4i in waiting():
		if not _asked.has(tile):
			missing.append(tile)
	_near_pending = not missing.is_empty()
	missing.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return centre_of(a).distance_to(here) < centre_of(b).distance_to(here))
	for k: int in range(mini(maxi(most * ASKED_PER_TILE - _asked.size(), 0), missing.size())):
		if paced and Time.get_ticks_usec() >= until:
			return
		ask_tile(missing[k])

func poll_tiles(until: int) -> void:
	_delivery_until = until
	for index: int in TAKEN_A_FRAME:
		if until >= 0 and Time.get_ticks_usec() >= until:
			break
		if not _ready_tiles.is_empty():
			var tile: Vector4i = _ready_tiles.keys()[0]
			finish_tile(_ready_tiles[tile], tile, until)
		elif _jobs.poll(1) == 0:
			break
	_delivery_until = -1

func ask_tile(tile: Vector4i) -> void:
	FrameBudget.begin(&"side_draw.ask")
	var owner := StringName("side_tiles:%s" % str(tile))
	_asked[tile] = owner
	_jobs.run(owner, _jobs.stamp(owner), SideDraw.pose_tile.bind(tile_job(tile)), took.bind(tile))
	FrameBudget.end(&"side_draw.ask")

func took(posed: Dictionary, tile: Vector4i) -> void:
	finish_tile(posed, tile, _delivery_until)

func finish_tile(posed: Dictionary, tile: Vector4i, until: int) -> void:
	_ready_tiles.erase(tile)
	var again: bool = _rebuild.has(tile) and built.has(tile)
	if pieces == null or (not again and (built.has(tile) or tile.x != _frame or not tile.y in _storeys or not within_reach(tile))):
		_asked.erase(tile)
		return
	var names: PackedStringArray = posed["missing"]
	if names.is_empty() and until >= 0:
		FrameBudget.begin(&"side_draw.models")
		var ready: bool = _kits.prime(pieces, posed["kits"], until)
		FrameBudget.end(&"side_draw.models")
		if not ready:
			_ready_tiles[tile] = posed
			return
	_asked.erase(tile)
	if not names.is_empty():
		_mesh_waits += 1
		FrameBudget.begin(&"side_draw.learn")
		learn(names)
		FrameBudget.end(&"side_draw.learn")
		if attached == null or not attached.budget.pacing.online:
			ask_tile(tile)
		return
	if again:
		free_tile(tile)
	take_tile(tile, posed)

func waiting() -> Array[Vector4i]:
	var missing: Array[Vector4i] = []
	if _frame < 0 or pieces == null or not _here.is_finite():
		return missing
	var radius: float = tile_reach()
	var first := Vector2i(((_here - Vector2.ONE * radius) / SidePieces.TILE).floor())
	var last := Vector2i(((_here + Vector2.ONE * radius) / SidePieces.TILE).floor())
	for storey: int in _storeys:
		for x: int in range(first.x, last.x + 1):
			for y: int in range(first.y, last.y + 1):
				var tile := Vector4i(_frame, storey, x, y)
				if span_of(tile).y > 0 and not built.has(tile) and within_reach(tile):
					missing.append(tile)
	return missing

func drawn_keys() -> Array[Vector4i]:
	var keys: Array[Vector4i] = []
	if _frame < 0 or pieces == null:
		return keys
	for tile: Vector4i in pieces.frame_tiles:
		if tile.x == _frame and tile.y in _storeys:
			keys.append(tile)
	if _frame == 0 and 0 in _storeys:
		for tile: Vector2i in pieces.tiles:
			keys.append(key_of(tile))
	return keys

static func centre_of(tile: Vector4i) -> Vector2:
	return Vector2((tile.z + 0.5) * SidePieces.TILE, (tile.w + 0.5) * SidePieces.TILE)

func tile_reach() -> float:
	return _reach + SidePieces.TILE * 0.75

func within_reach(tile: Vector4i) -> bool:
	return centre_of(tile).distance_to(_here) <= tile_reach()

func free_tile(tile: Vector4i) -> void:
	var node: Node3D = built.get(tile)
	if node == null:
		return
	for child: Node in node.find_children("*", "MultiMeshInstance3D", true, false):
		var layer := child as MultiMeshInstance3D
		if layer != null:
			instances -= layer.multimesh.instance_count
			layers -= 1
	instances -= int(node.get_meta(&"bank_pieces", 0))
	for holder: Node in node.get_children():
		if bool(holder.get_meta("faded", false)):
			if attached != null and attached.wall_fade != null:
				SideKitDraw.count_faded(holder, false, attached.wall_fade.kit_faded_rooms)
	_near_pending = true
	built.erase(tile)
	_tiles_version += 1
	_shown.erase(tile)
	_rebuild.erase(tile)
	remove_child(node)
	node.queue_free()

func tile_job(tile: Vector4i) -> Dictionary:
	var shown: PackedInt32Array = shown_records(tile)
	_shown[tile] = shown
	var records := PackedInt32Array()
	var kits := PackedInt32Array()
	var last_edge: int = -1
	var gap: bool = false
	for at: int in shown:
		var mesh_name: String = pieces.meshes[pieces.data[at * SidePieces.RECORD]]
		if mesh_name == BankMesh.MESH:
			continue
		var edge: int = pieces.data.decode_u32(at * SidePieces.RECORD + 17)
		if edge != last_edge:
			last_edge = edge
			gap = pieces.shell_gap(edge, tile.x)
		if gap:
			continue
		if SideKitDraw.is_kit(mesh_name):
			if not pieces.shell_wall(at):
				kits.append(at)
			continue
		if mesh_name != "tree" and not _files.has(mesh_name):
			if _files.is_read_only():
				_files = _files.duplicate()
			_files[mesh_name] = model_facts(mesh_name)
		records.append(at)
	if not _files.is_read_only():
		_files.make_read_only()
	var ground: GroundHeight = catalogue.layout.ground if catalogue != null and catalogue.layout != null else null
	if ground == null or not ground.has_land() or tile.x != 0 or tile.y != 0:
		ground = null
	else:
		ground = ground.frozen()
	var source: Dictionary = DistanceDial.numbers(catalogue)
	if not is_same(source, _dial_source):
		_dial_source = source
		_dial = source.duplicate(true)
		_dial.make_read_only()
	return {"tile": tile, "pieces": pieces, "records": records, "kits": kits, "banks": bank_records(tile), "facts": shared_facts(), "files": _files, "dial": _dial,
		"looks": _looks, "ground": ground}

func shared_facts() -> Dictionary:
	if not _facts.is_read_only():
		_facts.make_read_only()
	return _facts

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
			var own: bool = NatureKit.is_tree(base) or modelled(base)
			_facts[fact] = {"shape": shape != null, "foot": shape.get_aabb().position.y if shape != null else 0.0,
				"fit": fit_of(base, shape) if shape != null else Vector2.ONE, "own": own,
				"palette": shape != null and DialRanks.palette_drawn(shape, null)}

static func pose_tile(job: Dictionary) -> Dictionary:
	var tile: Vector4i = job["tile"]
	var table: SidePieces = job["pieces"]
	var facts: Dictionary = job["facts"]
	var files: Dictionary = job["files"]
	var dial: Dictionary = job["dial"]
	var looks: Dictionary = job["looks"]
	var ground: GroundHeight = job["ground"]
	var missing: Dictionary = {}
	var poses: Dictionary = {}
	var colours: Dictionary = {}
	var customs: Dictionary = {}
	var lines: Array = line_facts(table, tile)
	var acrosses: Dictionary = {}
	var land: Callable = land_of(ground, tile)
	for at: int in job["records"] as PackedInt32Array:
		var edge: int = table.data.decode_u32(at * SidePieces.RECORD + 17)
		var one: Dictionary = table.piece(Vector2i(tile.z, tile.w), at)
		var mesh_name: String = one["mesh"]
		var drawn: String = mesh_name
		var local := Vector3(float(one["x"]) - tile.z * SidePieces.TILE, float(one["z"]), -(float(one["y"]) - tile.w * SidePieces.TILE))
		var basis: Basis
		var colour: Color = one["colour"]
		if mesh_name == "tree":
			var classic: String = tree_of(float(one["x"]), float(one["y"]))
			mesh_name = NatureKit.trial_swap(looks, classic, int(floor(float(one["x"]) * 8.0)) * 7919 + int(floor(float(one["y"]) * 8.0)) * 104729)
			drawn = mesh_name
			var tree: Dictionary = facts.get(FACT_TREE + mesh_name, {})
			if tree.is_empty() or not facts.has(drawn):
				missing[FACT_TREE + mesh_name] = true
				missing[drawn] = true
				continue
			var rise: float = float(one["h"]) / maxf(float(tree["height"]), 0.001)
			basis = Basis(Vector3.UP, float(one["yaw"])).scaled(Vector3(rise, rise, rise))
			local.y -= ForestBand.SINK
		else:
			var file: Dictionary = files[mesh_name]
			drawn = variant_from(mesh_name, edge, float(one["x"]), float(one["y"]), bool(one.get("closes", false)), file)
			var layer: Dictionary = facts.get(drawn, {})
			if layer.is_empty():
				missing[drawn] = true
				continue
			if not bool(layer["shape"]):
				continue
			var fit: Vector2 = layer["fit"]
			var across: float = float(one["w"]) * fit.x
			var high: float = float(one["h"]) * fit.y
			if not low_tone(drawn).is_empty():
				high = minf(across, high)
			basis = Basis(Vector3.UP, float(one["yaw"])) * Basis.from_scale(Vector3(across, high, deep_of(mesh_name, drawn, across, fit.x)))
			if bool(file["modelled"]):
				local.y -= float(layer["foot"]) * high
			elif mesh_name in UNDERGROWTH:
				colour = lifted_colour(colour)
		var closes: bool = bool(one.get("closes", false)) and (mesh_name in SMALL or mesh_name in LEAFY)
		var pose := Transform3D(basis, local)
		if not acrosses.has(edge):
			acrosses[edge] = SideDial.across_of(lines[0].get(edge, []))
		var custom: Color = SideDial.custom_of(dial, mesh_name, str(one["role"]), pose, float(land.call(local.x, local.z)), acrosses[edge],
			nearest(lines[1], Vector2(local.x, local.z)))
		_pose([poses, colours, customs], drawn + CLOSING if closes else drawn, pose, colour, custom)
	var made: Dictionary = {}
	if missing.is_empty():
		for key: String in poses:
			made[key] = layer_of(key, poses[key] as Array, colours[key] as Array, customs[key] as Array, facts.get(key.trim_suffix(CLOSING), {}) as Dictionary)
	return {"missing": PackedStringArray(missing.keys()), "layers": made,
		"kits": SideKitDraw.prepare(table, job["kits"], span_in(table, tile)) if missing.is_empty() else {},
		"bank": bank_of(table, tile, job["banks"] as Array, ground) if missing.is_empty() else [[], 0]}

static func layer_of(key: String, list: Array, colours: Array, customs: Array, fact: Dictionary) -> Dictionary:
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
		var at: int = 0
		for k: int in chosen:
			var pose: Transform3D = list[k]
			poses.append(pose)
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
		parts[part] = [rows, chosen.size(), FarLevels.bias_of(poses), FarLevels.plan_of(poses)]
	return {"own": own, "dialled": dialled, "count": list.size(), "parts": parts}

static func line_facts(table: SidePieces, tile: Vector4i) -> Array:
	var courses: Dictionary = {}
	var openings := PackedVector2Array()
	var opening_roles: Dictionary = {}
	var course_roles: Dictionary = {}
	for k: int in range(table.roles.size()):
		if table.roles[k] in SideDial.OPENING_ROLES:
			opening_roles[k] = true
		elif table.roles[k] in SideDial.ROLES:
			course_roles[k] = true
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var key := Vector4i(tile.x, tile.y, tile.z + dx, tile.w + dy)
			var span: Vector2i = span_in(table, key)
			for at: int in range(span.x, span.x + span.y):
				var offset: int = at * SidePieces.RECORD
				var role: int = table.data[offset + 1] & SidePieces.ROLE_MASK
				var own: bool = dx == 0 and dy == 0
				if not opening_roles.has(role) and not (own and course_roles.has(role)):
					continue
				var place := Vector2((dx + table.data.decode_u16(offset + 2) / 65535.0) * SidePieces.TILE,
					-(dy + table.data.decode_u16(offset + 4) / 65535.0) * SidePieces.TILE)
				if opening_roles.has(role):
					openings.append(place)
				else:
					var edge: int = table.data.decode_u32(offset + 17)
					if not courses.has(edge):
						courses[edge] = []
					(courses[edge] as Array).append(place)
	return [courses, openings]

static func nearest(points: PackedVector2Array, place: Vector2) -> float:
	var best: float = INF
	for point: Vector2 in points:
		best = minf(best, point.distance_to(place))
	return best

static func _pose(into: Array, key: String, pose: Transform3D, colour: Color, custom: Color) -> void:
	for k: int in range(into.size()):
		if not (into[k] as Dictionary).has(key):
			into[k][key] = []
	(into[0][key] as Array).append(pose)
	(into[1][key] as Array).append(colour)
	(into[2][key] as Array).append(custom)

static func ranged(key: String) -> bool:
	return base_of(key) in SMALL and not key.ends_with(CLOSING)

static func base_of(key: String) -> String:
	return key.trim_suffix(CLOSING).get_slice(VARIANT, 0)

static func variant_of(mesh_name: String, edge: int, x: float, y: float, closes: bool = false) -> String:
	return variant_from(mesh_name, edge, x, y, closes, model_facts(mesh_name))

static func model_facts(mesh_name: String) -> Dictionary:
	var installed: Array = models_of(mesh_name).map(func(model: Variant) -> bool: return NatureKit.has(str(model)))
	installed.make_read_only()
	var closed: int = CLOSED_MODEL.get(mesh_name, -1)
	var result := {"models": installed, "modelled": not installed.is_empty() and bool(installed[0]),
		"closed": closed >= 0 and closed < installed.size() and bool(installed[closed])}
	result.make_read_only()
	return result

static func variant_from(mesh_name: String, edge: int, x: float, y: float, closes: bool, file: Dictionary) -> String:
	var installed: Array = file["models"]
	if installed.size() < 2 or not bool(file["modelled"]):
		return mesh_name
	if closes and bool(file["closed"]):
		return mesh_name + VARIANT + str(CLOSED_MODEL[mesh_name])
	var n: int = edge * 2654435761 if mesh_name in LINEAR else int(floor(x * 4.0)) * 73856093 ^ int(floor(y * 4.0)) * 19349663
	var at: int = posmod(n ^ (n >> 13), installed.size())
	return mesh_name + VARIANT + str(at) if bool(installed[at]) else mesh_name

func build_tile(tile: Vector4i) -> void:
	FrameBudget.begin(&"side_draw.poses")
	var posed: Dictionary = posed_here(tile)
	FrameBudget.end(&"side_draw.poses")
	take_tile(tile, posed)

func posed_here(tile: Vector4i) -> Dictionary:
	var job: Dictionary = tile_job(tile)
	var posed: Dictionary = pose_tile(job)
	var names: PackedStringArray = posed["missing"]
	if not names.is_empty():
		learn(names)
		job["facts"] = shared_facts()
		posed = pose_tile(job)
	return posed

func take_tile(tile: Vector4i, posed: Dictionary) -> void:
	FrameBudget.begin(&"side_draw.layers")
	var node := Node3D.new()
	node.name = "Tile_%d_%d_%d_%d" % [tile.x, tile.y, tile.z, tile.w]
	node.position = tile_position(tile)
	node.visible = tile.x == _frame and tile.y in _storeys
	var made: Dictionary = posed["layers"]
	for key: String in made:
		var layer_facts: Dictionary = made[key]
		var mesh_name: String = base_of(key)
		var own: bool = bool(layer_facts["own"])
		var dialled: bool = bool(layer_facts["dialled"])
		var mesh: Mesh = mesh_of(shape_of(key))
		var layer_material: Material = null
		if not own:
			if mesh_name in CANOPY_PIECES:
				layer_material = Palette.crowned(canopy_material(mesh), mesh, 0) if mesh_name == "crown" else canopy_material(mesh)
			else:
				layer_material = SideDial.material() if dialled else material()
		var parts: Dictionary = layer_facts["parts"]
		for part: Vector2i in parts:
			var row: Array = parts[part]
			var piece_multi := MultiMesh.new()
			piece_multi.transform_format = MultiMesh.TRANSFORM_3D
			piece_multi.use_colors = not own
			piece_multi.use_custom_data = dialled
			piece_multi.mesh = mesh
			piece_multi.instance_count = int(row[1])
			piece_multi.buffer = row[0]
			var layer := MultiMeshInstance3D.new()
			layer.name = "Side_" + key.replace(":", "_").replace(VARIANT, "_v")
			layer.multimesh = piece_multi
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
			part_node(node, part).add_child(layer)
			layers += 1
		instances += int(layer_facts["count"])
	FrameBudget.end(&"side_draw.layers")
	FrameBudget.begin(&"side_draw.banks")
	var banked: int = add_bank(node, posed["bank"] as Array)
	FrameBudget.end(&"side_draw.banks")
	node.set_meta(&"bank_pieces", banked)
	instances += banked
	FrameBudget.begin(&"side_draw.kits")
	var kits: Vector2i = _kits.build(pieces, node, posed["kits"])
	FrameBudget.end(&"side_draw.kits")
	instances += kits.x
	layers += kits.y
	FrameBudget.begin(&"side_draw.add")
	add_child(node)
	FrameBudget.end(&"side_draw.add")
	built[tile] = node
	KitLoad.when_in(ModelMeshes.under(node), _renew_tile.bind(tile, node.get_instance_id()))
	_tiles_version += 1

func bank_records(tile: Vector4i) -> Array:
	var found: Array = []
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var key := Vector4i(tile.x, tile.y, tile.z + dx, tile.w + dy)
			var span: Vector2i = span_of(key)
			if span.y <= 0:
				continue
			var indexed: bool = pieces.bank_offsets.has(span.x)
			var offsets: PackedInt32Array = pieces.bank_offsets.get(span.x, PackedInt32Array())
			var length: int = offsets.size() if indexed else span.y
			for i: int in length:
				var at: int = span.x + (offsets[i] if indexed else i)
				if pieces.meshes[pieces.data[at * SidePieces.RECORD]] != BankMesh.MESH:
					continue
				if shows(pieces.data.decode_u32(at * SidePieces.RECORD + 17)):
					found.append([Vector2i(key.z, key.w), at])
	return found

static func bank_of(table: SidePieces, tile: Vector4i, records: Array, ground: GroundHeight) -> Array:
	var centres := PackedVector3Array()
	var widths := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var tints := PackedColorArray()
	var sides := PackedInt32Array()
	var own: int = 0
	var size: float = SidePieces.TILE
	for record: Array in records:
		var at: int = record[1]
		var from: Vector2i = record[0]
		var one: Dictionary = table.piece(from, at)
		var local := Vector3(float(one["x"]) - tile.z * size, float(one["z"]), -(float(one["y"]) - tile.w * size))
		if from == Vector2i(tile.z, tile.w):
			own += 1
		elif local.x < -BankMesh.REACH_MARGIN or local.x > size + BankMesh.REACH_MARGIN or local.z > BankMesh.REACH_MARGIN or local.z < -size - BankMesh.REACH_MARGIN:
			continue
		centres.append(local)
		widths.append(float(one["w"]))
		heights.append(float(one["h"]))
		tints.append(one["colour"])
		sides.append(table.data.decode_u32(at * SidePieces.RECORD + 17))
	if own == 0:
		return [[], 0]
	return [BankMesh.arrays_of(centres, widths, heights, tints, Rect2(0.0, -size, size, size), Vector2(tile.z * size, tile.w * size),
		land_of(ground, tile), sides), own]

func add_bank(node: Node3D, bank: Array) -> int:
	var shape: ArrayMesh = BankMesh.mesh_of(bank[0] as Array)
	if shape != null:
		var layer := MeshInstance3D.new()
		layer.name = "Side_bank"
		layer.mesh = shape
		layer.material_override = material()
		DrawReach.none(layer)
		layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		layer.set_meta("decorative", true)
		node.add_child(layer)
	return int(bank[1])

static func land_of(ground: GroundHeight, tile: Vector4i) -> Callable:
	if ground == null:
		return func(_x: float, _z: float) -> float: return NAN
	var east: float = tile.z * SidePieces.TILE
	var south: float = -tile.w * SidePieces.TILE
	return func(x: float, z: float) -> float: return ground.land_at_point(x + east, z + south)

func material() -> Material:
	if _material == null:
		_material = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.MATTE)
	return _material

func canopy_material(shape: Mesh) -> Material:
	if shape == null:
		return material()
	if not shape.has_meta(&"side_canopy_material"):
		var leaf := shape.surface_get_material(0) as StandardMaterial3D if shape.get_surface_count() > 0 else null
		var source: StandardMaterial3D = null
		if leaf != null and leaf.albedo_texture != null:
			source = leaf.duplicate() as StandardMaterial3D
			source.albedo_color = Color.WHITE
		shape.set_meta(&"side_canopy_material", Palette.foliage(Palette.shade(source, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE)))
	return shape.get_meta(&"side_canopy_material")

func mesh_of(mesh_name: String) -> Mesh:
	return ModelMeshes.keep(_meshes, mesh_name, piece_mesh.bind(mesh_name))

func course_piece(mesh_name: String, wide: float) -> Dictionary:
	var mesh: Mesh = mesh_of(mesh_name)
	if mesh == null:
		return {}
	var base: String = base_of(mesh_name)
	var fit: Vector2 = fit_of(base, mesh)
	return {"mesh": mesh, "depth": mesh.get_aabb().size.z * deep_of(base, mesh_name, wide * fit.x, fit.x), "modelled": modelled(base)}

static func piece_mesh(key: String) -> Mesh:
	var mesh_name: String = key.trim_suffix(CLOSING)
	var made: Mesh = null
	if mesh_name == BankMesh.MESH:
		made = null
	elif NatureKit.is_tree(mesh_name):
		made = tree_mesh(mesh_name)
	elif modelled(base_of(mesh_name)):
		var models: Array = models_of(base_of(mesh_name))
		var at: int = int(mesh_name.get_slice(VARIANT, 1)) if mesh_name.contains(VARIANT) else 0
		made = NatureMeshes.mesh(str(models[clampi(at, 0, models.size() - 1)]))
		if made != null and base_of(mesh_name) in LEAFY:
			made = leaves(made, key.ends_with(CLOSING))
		elif made != null and (SideDial.lines(base_of(mesh_name), "core") or not low_tone(mesh_name).is_empty()):
			made = in_palette(made, low_tone(mesh_name))
	elif mesh_name == "crown":
		made = TreeLeaves.crown(0)
	elif mesh_name == "limb":
		made = limb()
	elif mesh_name == "block":
		made = block()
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

static func modelled(mesh_name: String) -> bool:
	return not model_of(mesh_name).is_empty() and NatureKit.has(model_of(mesh_name))

static func model_of(mesh_name: String) -> String:
	var models: Array = models_of(mesh_name)
	return "" if models.is_empty() else str(models[0])

static func models_of(mesh_name: String) -> Array:
	for pair: String in OS.get_environment(MODEL_TRIAL_ENV).split(",", false):
		if pair.get_slice("=", 0) == mesh_name:
			return [pair.get_slice("=", 1)]
	return MODEL_OF.get(mesh_name, [])

static func deep_of(mesh_name: String, drawn: String, across: float, fit_x: float) -> float:
	var deep: float = float(THIN.get(mesh_name, 0.0)) * fit_x
	if low_tone(drawn).is_empty() and DEEPER.has(mesh_name):
		deep = across * float(DEEPER[mesh_name])
	return deep if deep > 0.0 else across

static func low_tone(drawn: String) -> Array:
	var looks: Dictionary = LOW_LOOK.get(base_of(drawn), {})
	var at: int = int(drawn.get_slice(VARIANT, 1)) if drawn.contains(VARIANT) else 0
	return [looks[at]] if looks.has(at) else []

static func fit_of(mesh_name: String, shape: Mesh) -> Vector2:
	var facts: Dictionary = (shape as StandInMesh.Shape).facts if shape is StandInMesh.Shape else {}
	if facts.is_empty():
		var box: AABB = shape.get_aabb() if shape != null else AABB(Vector3.ZERO, Vector3.ONE)
		var long: float = box.size.x if mesh_name in LINEAR else maxf(box.size.x, box.size.z)
		return Vector2(1.0 / maxf(long, 0.001), 1.0 / maxf(box.size.y, 0.001))
	var length: float = (facts["extent"] as Vector3).x if mesh_name in LINEAR else 2.0 * float(facts["radius"])
	return Vector2(1.0 / maxf(length, 0.001), 1.0 / maxf(float(facts["height"]), 0.001))

static func leaves(source: Mesh, closes: bool = false) -> Mesh:
	var copy: Mesh = GpuReadback.copy(source)
	for surface: int in range(copy.get_surface_count()):
		var own: Material = source.surface_get_material(surface)
		if own is StandardMaterial3D:
			copy.surface_set_material(surface, Palette.crowned(Palette.foliage(Palette.shade(own as StandardMaterial3D, Color.WHITE, 1.0), closes), source, surface))
		elif own is ShaderMaterial:
			copy.surface_set_material(surface, Palette.crowned(Palette.foliage(own as ShaderMaterial, closes), source, surface))
	return copy

static func shape_of(key: String) -> String:
	return key if base_of(key) in LEAFY else key.trim_suffix(CLOSING)

static func in_palette(source: Mesh, tone: Array = []) -> Mesh:
	var copy: Mesh = GpuReadback.copy(source)
	var tint: Color = tone[0] if not tone.is_empty() else Color.WHITE
	for surface: int in range(copy.get_surface_count()):
		var own: Material = source.surface_get_material(surface)
		if own is StandardMaterial3D:
			copy.surface_set_material(surface, Palette.shade(own as StandardMaterial3D, tint, LOW_SATURATION if not tone.is_empty() else 1.0))
		elif own != null:
			copy.surface_set_material(surface, own)
	return copy

static func tree_mesh(kind: String) -> Mesh:
	var source: Mesh = TerrainDressing.mesh_for(kind)
	var colours: Array = Palette.for_room({})
	var copy: Mesh = GpuReadback.copy(source)
	for surface: int in range(copy.get_surface_count()):
		var own := source.surface_get_material(surface) as StandardMaterial3D
		if own != null:
			copy.surface_set_material(surface, Palette.crowned(Palette.foliage(Palette.shade(own, colours[0], float(colours[1]))), source, surface))
	return copy

static func tree_of(x: float, y: float) -> String:
	var n: int = int(floor(x * 8.0)) * 73856093 ^ int(floor(y * 8.0)) * 19349663
	return TREES[posmod(n ^ (n >> 13), TREES.size())]

static func lifted_colour(colour: Color) -> Color:
	return Color.from_hsv(colour.h, minf(colour.s, UNDERGROWTH_SATURATION), maxf(colour.v, UNDERGROWTH_VALUE), colour.a)

static func limb() -> Mesh:
	var shape := CylinderMesh.new()
	shape.top_radius = 0.5
	shape.bottom_radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 6
	shape.rings = 1
	var arrays: Array = shape.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var turn := Basis(Vector3.FORWARD, PI / 2.0)
	for i: int in range(vertices.size()):
		vertices[i] = turn * vertices[i]
		normals[i] = turn * normals[i]
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var made := ArrayMesh.new()
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

const BLOCK_BEVEL: float = 0.12
const BLOCK_DEPTH: float = 0.8
const BLOCK_SHIFT: float = 0.03
static func block() -> Mesh:
	var shape := BoxMesh.new()
	shape.subdivide_width = 1
	shape.subdivide_height = 1
	shape.subdivide_depth = 1
	var arrays: Array = shape.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var core := Vector3.ONE * (0.5 - BLOCK_BEVEL)
	for i: int in range(vertices.size()):
		var at: Vector3 = vertices[i]
		var inner: Vector3 = at.clamp(-core, core)
		var out: Vector3 = at - inner
		var place: int = hash(Vector3i(roundi(at.x * 100.0), roundi(at.y * 100.0), roundi(at.z * 100.0)))
		var made: Vector3 = at
		if out.length() > 0.0001:
			normals[i] = out.normalized()
			made = inner + normals[i] * BLOCK_BEVEL
		var shift := Vector3(float(place & 255), float((place >> 8) & 255), float((place >> 16) & 255)) / 255.0 - Vector3(0.5, 0.5, 0.5)
		made += shift * BLOCK_SHIFT * 2.0
		if at.y < 0.0:
			made.y = -0.5
		made.z *= BLOCK_DEPTH
		normals[i] = Vector3(normals[i].x, normals[i].y, normals[i].z / BLOCK_DEPTH).normalized()
		vertices[i] = made + Vector3(0.0, 0.5, 0.0)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var made_mesh := ArrayMesh.new()
	GpuReadback.add_held(made_mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made_mesh

static func box() -> Mesh:
	var shape := BoxMesh.new()
	return lifted(shape)

static func lifted(shape: PrimitiveMesh) -> Mesh:
	var arrays: Array = shape.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in range(vertices.size()):
		vertices[i].y += 0.5
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var made := ArrayMesh.new()
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
