extends WindowHook

const CLUTTER_SHADER: Shader = preload("res://src/runtime/world/shaders/cover_clutter.gdshader")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const EAR_LENGTH: float = 0.16
const EAR_WIDTH: float = 1.8
const CHUNKS: Dictionary = {"cover": 2, "grass": 1}
const COVER: StringName = &"cover.settle"
const GRASS: StringName = &"grass.settle"
const POSES: StringName = &"cover_poses"
const PLANS_AT_ONCE: int = 3
const KEEP_MARGIN: float = 24.0
const FOCUS_STEP: float = 4.0
const COUNT_FRAMES: int = 12
const BUDGETS: Dictionary = {"near": {"clump": 14000, "model": 260, "clump_kind": 4000, "model_kind": 90, "grass": 9000}}
const FILL_SHARE: float = 0.7
const PATH_CLEAR: float = 0.32
const PATH_CLEAR_TREE: float = 0.12
const VERGE_PIECES: Array[String] = ["apple_tree"]
const STEEP: float = 0.7
const WATER_CLEAR: float = 0.25
const WET_REACH: float = 3.0
const WORN_EDGE: float = 0.5
const ROAD_STONE_REACH: float = 0.4
const ROAD_STONE_CENTRE: float = 0.12
const ROAD_STONE_CENTRE_KEEP: float = 0.2
const ROAD_STONE_VERGE: float = 0.3
const ROAD_STONE_VERGE_KEEP: float = 0.45
const WORN_KEEP: float = 0.45
const CLEAR_RING: int = 1

var shown: bool = true
var threaded: bool = true
var detail: String = ""
var layer: String = "cover"
var chunks: Dictionary[Vector2i, Node3D] = {}
var _stale: Dictionary[Vector2i, Object] = {}
var chunk_builds: int = 0

var _surface: Object = null
var _source: CoverPlan.Source = null
var _origin := Vector3i(1 << 30, 0, 0)
var _tier: String = ""
var _focus := Vector2(INF, INF)
var _jobs := JobQueue.new()
var _asked: Dictionary[Vector2i, bool] = {}
var _source_asked: bool = false
var _plans: Dictionary[Vector2i, Array] = {}
var _progress: Dictionary[Vector2i, Array] = {}
var _wanted: Array[Vector2i] = []
var _totals: Dictionary[String, int] = {}
var _meshes: Dictionary[String, Mesh] = {}
var _cells: Dictionary[Vector2i, Array] = {}
var _claims: Dictionary = {}
var _claims_read: bool = false
var _frames: int = 0

const FOOT_MARGIN: float = 0.5
const SOURCE: StringName = &"cover_clutter_source"
const PLANS: StringName = &"cover_clutter_plans"

func _init() -> void:
	name = "CoverClutter"

func _ready() -> void:
	if layer == "grass":
		name = "GrassClutter"

func _exit_tree() -> void:
	_jobs.drain(false)

func _process(_delta: float) -> void:
	FrameBudget.begin(&"cover_clutter")
	process_frame_work()
	FrameBudget.end()

func building() -> bool:
	return visible and (not _wanted.is_empty() or not _stale.is_empty() or (_source == null and _source_asked))

func tier() -> String:
	return detail if CoverPlan.DETAIL.has(detail) else GraphicsSettings.live_prop_detail()

func chunk_size() -> int:
	return int(CHUNKS.get(layer, 2))

func reach() -> float:
	var d: Dictionary = CoverPlan.DETAIL[_tier if CoverPlan.DETAIL.has(_tier) else "normal"]
	return float(d["grass_reach"] if layer == "grass" else d["reach"])

func dial_of(window: MapWindow) -> Dictionary:
	return DistanceDial.numbers(window.catalogue if window != null else null)

static func budgets(dial: Dictionary, tier_name: String) -> Dictionary:
	var all: Dictionary = (dial.get("cover", {}) as Dictionary).get("budgets", BUDGETS)
	var row: Dictionary = all.get(tier_name, all.get("near", BUDGETS["near"]))
	var out: Dictionary = row.duplicate()
	out["fill_share"] = float((dial.get("cover", {}) as Dictionary).get("fill_share", FILL_SHARE))
	return out

func process_frame_work() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	visible = shown and window.details_shown and window.active_frame == MapLayout.WORLD
	var terrain: Object = window.surround.terrain
	var surface: Object = terrain.get("surface") if visible and terrain != null else null
	if surface != null and (not bool(surface.get("loaded")) or (surface.get("cover_cells") as Array).is_empty()):
		surface = null
	var focus: Vector2 = focus_point(window) if surface != null else Vector2.INF
	var changed: bool = surface != null and (not is_same(surface, _surface) or window.origin != _origin or tier() != _tier)
	var moving: bool = surface != null and focus.distance_to(_focus) > FOCUS_STEP
	var needed: bool = surface != null and (changed or moving or building())
	var owner: StringName = GRASS if layer == "grass" else COVER
	var started: int = Time.get_ticks_usec()
	var left: int = window.budget.take(owner, MapWindow.PRIORITY_FILL if needed else -1)
	if left <= 0:
		return
	_jobs.poll(1 if window.budget.pacing.online else PLANS_AT_ONCE)
	if visible and refresh(window, surface, changed):
		if changed or moving:
			_focus = focus
			seek(window)
		if not _wanted.is_empty() or not _stale.is_empty():
			settle(window, started + left)
		_frames += 1
		if _frames % COUNT_FRAMES == 0:
			count_shown(window)
	window.budget.spent(owner, Time.get_ticks_usec() - started)

func settle(window: MapWindow, until: int) -> void:
	if not _wanted.is_empty():
		ask(window, until)
	for chunk: Vector2i in _wanted.duplicate():
		if Time.get_ticks_usec() >= until:
			break
		if _plans.has(chunk) and build_chunk(window, chunk, until):
			_wanted.erase(chunk)
	renew_stale(until)

func refresh(window: MapWindow, surface: Object, changed: bool) -> bool:
	if surface == null:
		if _surface != null:
			clear_all()
			_forget_source()
		_surface = null
		return false
	if changed:
		clear_all()
		if not is_same(surface, _surface):
			_forget_source()
		_surface = surface
		_origin = window.origin
		_tier = tier()
		_focus = Vector2(INF, INF)
	if _source == null and not _source_asked:
		_source_asked = true
		var country: Image = window.surround.terrain.get("country") as Image
		_jobs.run(SOURCE, _jobs.stamp(SOURCE), CoverPlan.source_of.bind(surface.get("cover_cells"), str(surface.get("bake_dir")),
			(surface.get("surface_info") as Dictionary).get("ground_field"), int(surface.get("west")), int(surface.get("north")),
			surface.get("classes"), country, int(surface.get("width"))),
			func(made: CoverPlan.Source) -> void: _source = made)
		if not threaded:
			_jobs.drain()
			_jobs.poll(1)
	return _source != null

func _forget_source() -> void:
	_jobs.bump(SOURCE)
	_source = null
	_source_asked = false

func clear_all() -> void:
	_jobs.bump(PLANS)
	_asked.clear()
	for chunk: Vector2i in chunks.keys():
		free_chunk(chunk)
	_plans.clear()
	_progress.clear()
	_wanted.clear()
	_totals.clear()
	_cells.clear()
	_claims.clear()
	_claims_read = false

func focus_point(window: MapWindow) -> Vector2:
	var here := Vector3.ZERO
	if window.catalogue.rooms.has(window.current):
		here = window.center(window.current)
	return Vector2(here.x + window.origin.x * Grid.SIZE, here.z - window.origin.y * Grid.SIZE)

func seek(_window: MapWindow) -> void:
	var size: int = chunk_size()
	var far_reach: float = reach()
	for chunk: Vector2i in chunks.keys():
		if CoverPlan.chunk_box(chunk, size).get_center().distance_to(_focus) > far_reach + KEEP_MARGIN + size * Grid.SIZE:
			free_chunk(chunk)
			_plans.erase(chunk)
			_asked.erase(chunk)
	var cell := Vector2i(roundi(_focus.x / Grid.SIZE), roundi(-_focus.y / Grid.SIZE))
	var span: int = ceili(far_reach / (size * Grid.SIZE)) + 1
	var mid := Vector2i(floori(cell.x / float(size)), floori(cell.y / float(size)))
	var found: Array = []
	for dx: int in range(-span, span + 1):
		for dy: int in range(-span, span + 1):
			var chunk: Vector2i = mid + Vector2i(dx, dy)
			if chunks.has(chunk):
				continue
			var far: float = CoverPlan.chunk_box(chunk, size).get_center().distance_to(_focus)
			if far <= far_reach + size * Grid.SIZE * 0.71:
				found.append([far, chunk])
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	_wanted.clear()
	for e: Array in found:
		_wanted.append(e[1])
	for chunk: Vector2i in _progress.keys():
		if not chunk in _wanted:
			var by_mesh: Dictionary = _progress[chunk][1]
			for key: String in by_mesh:
				var family: String = family_of(key)
				_totals["all|" + family] = maxi(0, int(_totals.get("all|" + family, 0)) - (by_mesh[key] as Array).size())
			_progress.erase(chunk)
			_plans.erase(chunk)
			_asked.erase(chunk)

func family_of(key: String) -> String:
	if layer == "grass":
		return "grass"
	return "clump" if key.begins_with("clump|") else "model"

func ask(window: MapWindow, until: int) -> void:
	var running: int = 0
	for chunk: Vector2i in _asked:
		running += 0 if _plans.has(chunk) else 1
	var size: int = chunk_size()
	var dial: Dictionary = dial_of(window)
	var plan: Callable = CoverPlan.plan_grass_chunk if layer == "grass" else CoverPlan.plan_chunk
	for chunk: Vector2i in _wanted:
		if running >= PLANS_AT_ONCE or Time.get_ticks_usec() >= until:
			return
		if _asked.has(chunk):
			continue
		_asked[chunk] = true
		running += 1
		var key: Vector2i = chunk
		_jobs.run(PLANS, _jobs.stamp(PLANS), plan.bind(_source, chunk, size, CoverPlan.DETAIL[_tier], dial, clear_of(window, chunk, size)),
			func(rows: Array) -> void: _plans[key] = rows)
		if not threaded:
			_jobs.drain()
			_jobs.poll(1)

func clear_of(window: MapWindow, chunk: Vector2i, size: int) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for i: int in range(-CLEAR_RING, size + CLEAR_RING):
		for j: int in range(-CLEAR_RING, size + CLEAR_RING):
			for room: Array in cell_open(window, Vector2i(chunk.x * size + i, chunk.y * size + j))[1]:
				var id: String = room[0]
				if seen.has(id):
					continue
				seen[id] = true
				var view: MapRoomView = window.views.get(id) as MapRoomView if window.views.has(id) else null
				out.append(PiecePlacer.clear_of(RoomArea.of(view), room[1]))
	return out

func cell_open(window: MapWindow, cell: Vector2i) -> Array:
	if _cells.has(cell):
		return _cells[cell]
	var layout: MapLayout = window.catalogue.layout
	var at := Vector3i(cell.x, cell.y, 0)
	var open: bool = true
	var rooms: Array = []
	var here: Array = layout.rooms_at(MapLayout.WORLD, at)
	if here.is_empty():
		open = layout.cell_free(MapLayout.WORLD, at)
	else:
		for id: Variant in here:
			open = open and layout.ground.land_holds(str(id))
			var middle: Vector2 = layout.rect_of(str(id)).get_center()
			rooms.append([str(id), Vector2(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)])
	if not _claims_read:
		_claims = SpaceRead.footprints(layout, MapLayout.WORLD)
		_claims_read = true
	var feet: Array[Rect2] = []
	if _claims.has(at):
		var foot: Rect2 = FootRead.footprint_rect(layout, StringName(str(_claims[at])))
		if foot.has_area():
			feet.append(Rect2(foot.position.x * Grid.SIZE, -foot.end.y * Grid.SIZE, foot.size.x * Grid.SIZE, foot.size.y * Grid.SIZE))
	_cells[cell] = [open, rooms, feet]
	return _cells[cell]

func ground_for(window: MapWindow, p: Vector2, path_clear: float = PATH_CLEAR) -> float:
	var layout: MapLayout = window.catalogue.layout
	var cell: Array = cell_open(window, CoverPlan.cell_of(p))
	if not bool(cell[0]):
		return NAN
	for foot: Rect2 in cell[2]:
		if foot.grow(FOOT_MARGIN).has_point(p):
			return NAN
	var y: float = layout.ground.at(p.x, p.y)
	var slope: float = maxf(absf(layout.ground.at(p.x + 0.5, p.y) - y), absf(layout.ground.at(p.x, p.y + 0.5) - y)) / 0.5
	if slope > STEEP:
		return NAN
	var water: float = layout.ground.water_near(p.x, p.y, 0.5)
	if not is_nan(water) and water > y - WATER_CLEAR:
		return NAN
	var paint: Array = paint_of(window)
	if maps_refuse(p, int(_surface.get("west")), int(_surface.get("north")), int(_surface.get("width")), _surface.get("classes"), paint[0],
			paint[1], path_clear):
		return NAN
	return y

func paint_of(window: MapWindow) -> Array:
	var terrain: Object = window.surround.terrain
	var paint_holder: Object = terrain.get("paint") if terrain != null else null
	var paint: Image = paint_holder.get("paint") if paint_holder != null else null
	return [paint, paint_holder.get("paint_origin") if paint != null else Vector2i.ZERO]

static func maps_refuse(p: Vector2, west: int, north: int, width: int, classes: Image, paint: Image, paint_origin: Vector2i,
		path_clear: float = PATH_CLEAR) -> bool:
	if classes != null:
		var per: float = float(classes.get_width()) / maxf(float(width), 1.0)
		var u: int = clampi(floori((p.x / Grid.SIZE - west + 0.5) * per), 0, classes.get_width() - 1)
		var v: int = clampi(floori((north + 0.5 + p.y / Grid.SIZE) * per), 0, classes.get_height() - 1)
		if LandClasses.is_water(classes.get_pixel(u, v)):
			return true
	return path_g(p, west, north, paint, paint_origin) < path_clear

static func path_g(p: Vector2, west: int, north: int, paint: Image, paint_origin: Vector2i) -> float:
	if paint == null:
		return 1.0
	var fine: float = WorldSurfaceScript.FINE_PER_CELL
	var fx: int = floori((p.x / Grid.SIZE - (west - 0.5)) * fine) - paint_origin.x
	var fy: int = floori(((north + 0.5) + p.y / Grid.SIZE) * fine) - paint_origin.y
	if fx >= 0 and fy >= 0 and fx < paint.get_width() and fy < paint.get_height():
		return paint.get_pixel(fx, fy).g
	return 1.0

func wet_at(window: MapWindow, p: Vector2) -> bool:
	return not is_nan(window.catalogue.layout.ground.water_near(p.x, p.y, WET_REACH))

static func within(total: int, budget: int, start: float, counted: bool, fill_share: float) -> bool:
	if counted:
		return true
	return total < (budget if start <= 0.0 else int(budget * fill_share))

func build_chunk(window: MapWindow, chunk: Vector2i, until: int = 0) -> bool:
	var rows: Array = _plans[chunk]
	var budget: Dictionary = budgets(dial_of(window), _tier)
	var fill_share: float = float(budget["fill_share"])
	var dial_on: bool = DistanceDial.on(dial_of(window))
	if not _progress.has(chunk):
		_progress[chunk] = [0, {}]
	var progress: Array = _progress[chunk]
	var by_mesh: Dictionary = progress[1]
	var size: int = chunk_size()
	var corner: Rect2 = CoverPlan.chunk_box(chunk, size)
	var base := Vector3(corner.position.x - _origin.x * Grid.SIZE, -_origin.z * Grid.LEVEL_HEIGHT, corner.position.y + _origin.y * Grid.SIZE)
	var paint: Array = paint_of(window)
	while int(progress[0]) < rows.size():
		if until > 0 and (int(progress[0]) & 31) == 0 and Time.get_ticks_usec() >= until:
			return false
		var row: Array = rows[int(progress[0])]
		progress[0] = int(progress[0]) + 1
		var piece: String = row[0]
		var p: Vector2 = row[1]
		var height: float = row[3]
		if piece == "marsh_blades" and wet_at(window, p):
			piece = "reed"
		if layer == "grass" and piece != "fine_worn" and path_g(p, int(_surface.get("west")), int(_surface.get("north")), paint[0], paint[1]) < WORN_EDGE:
			if CoverPlan.hash_at(p, 91) > WORN_KEEP:
				continue
			piece = "fine_worn"
			height = CoverPlan.height_of(piece, CoverPlan.hash_at(p, 92))
		var on_way: bool = piece == "road_stone"
		if on_way:
			var g: float = path_g(p, int(_surface.get("west")), int(_surface.get("north")), paint[0], paint[1])
			if g < ROAD_STONE_CENTRE and CoverPlan.hash_at(p, 94) > ROAD_STONE_CENTRE_KEEP:
				continue
			if g >= ROAD_STONE_REACH or (g >= ROAD_STONE_VERGE and CoverPlan.hash_at(p, 93) > ROAD_STONE_VERGE_KEEP):
				continue
		var look: Array = look_of(piece, row[4], fposmod(float(row[2]) * 1.618, 1.0))
		if look.is_empty():
			continue
		var key: String = look[0]
		var family: String = family_of(key)
		var start: float = float(row[5]) if row.size() > 5 else 0.0
		var counted: bool = row.size() > 6 and int(row[6]) == int(PiecePlacer.CODES[PiecePlacer.COUNT]) \
			and str(PiecePlacer.kind_row(piece).get("class", "")) == PiecePlacer.COUNT
		var kind_cap: int = int(budget.get(family + "_kind", 1 << 30))
		if not within(int(_totals.get(key, 0)) + (by_mesh.get(key, []) as Array).size(), kind_cap, start, counted, fill_share) \
				or not within(int(_totals.get("all|" + family, 0)), int(budget.get(family, 1 << 30)), start, counted, fill_share):
			continue
		var y: float = ground_for(window, p, -1.0 if on_way else (PATH_CLEAR_TREE if piece in VERGE_PIECES else PATH_CLEAR))
		if is_nan(y):
			continue
		var scale: float = float(look[2]) * height
		var at := Vector3(p.x - _origin.x * Grid.SIZE, y - _origin.z * Grid.LEVEL_HEIGHT - float(look[3]) * scale, p.y + _origin.y * Grid.SIZE)
		if not by_mesh.has(key):
			by_mesh[key] = []
		var custom := Color(start, float(row[6]), float(row[7]), 0.0) if dial_on and row.size() > 7 else Color(0, 0, 0, 0)
		by_mesh[key].append([Transform3D(Basis(Vector3.UP, float(row[2])).scaled(Vector3.ONE * scale), at - base), custom])
		_totals["all|" + family] = int(_totals.get("all|" + family, 0)) + 1
	_progress.erase(chunk)
	var node := Node3D.new()
	node.name = "%s_%d_%d" % ["Grass" if layer == "grass" else "Cover", chunk.x, chunk.y]
	node.position = base
	for key: String in by_mesh:
		node.add_child(batch_of(key, by_mesh[key]))
		_totals[key] = int(_totals.get(key, 0)) + (by_mesh[key] as Array).size()
	add_child(node)
	chunks[chunk] = node
	chunk_builds += 1
	var stand_ins: PackedStringArray = ModelMeshes.under(node)
	if not stand_ins.is_empty():
		node.set_meta(POSES, by_mesh)
		KitLoad.when_in(stand_ins, _renew_chunk.bind(chunk, node.get_instance_id()))
	return true

func _renew_chunk(chunk: Vector2i, id: int) -> void:
	var node: Node3D = chunks.get(chunk)
	if node != null and node.get_instance_id() == id:
		_stale[chunk] = node

func renew_stale(until: int) -> void:
	for chunk: Vector2i in _stale.keys():
		if Time.get_ticks_usec() >= until:
			return
		var node: Object = _stale[chunk]
		_stale.erase(chunk)
		if is_instance_valid(node) and chunks.get(chunk) == node:
			rebatch(node as Node3D)

func rebatch(node: Node3D) -> void:
	var by_mesh: Dictionary = node.get_meta(POSES, {})
	for child: Node in node.get_children():
		var batch := child as MultiMeshInstance3D
		if batch != null:
			var key: String = batch.get_meta("key", "")
			_totals[key] = maxi(0, int(_totals.get(key, 0)) - batch.multimesh.instance_count)
			node.remove_child(batch)
			batch.queue_free()
	for key: String in by_mesh:
		node.add_child(batch_of(key, by_mesh[key]))
		_totals[key] = int(_totals.get(key, 0)) + (by_mesh[key] as Array).size()
	node.remove_meta(POSES)

func batch_of(key: String, poses: Array) -> MultiMeshInstance3D:
	var mesh: Mesh = model_mesh(key.trim_prefix("model|")) if key.begins_with("model|") else _meshes[key]
	var on: bool = key.begins_with("clump|") or DialRanks.palette_drawn(mesh, null)
	var kept: Array = poses.filter(func(e: Array) -> bool: return on or (e[1] as Color).r <= 0.0)
	kept.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as Color).r < (b[1] as Color).r)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = on
	multi.mesh = mesh
	multi.instance_count = kept.size()
	var ranks := PackedFloat32Array()
	var base: int = 0
	var feet := AABB()
	for k: int in range(kept.size()):
		var pose: Transform3D = kept[k][0]
		multi.set_instance_transform(k, pose)
		feet = AABB(pose.origin, Vector3.ZERO) if k == 0 else feet.expand(pose.origin)
		if on:
			var custom: Color = kept[k][1]
			multi.set_instance_custom_data(k, custom)
			if custom.r > 0.0:
				ranks.append(custom.r)
			else:
				base += 1
	var batch := MultiMeshInstance3D.new()
	batch.name = key.replace("|", "_")
	batch.multimesh = multi
	DrawReach.none(batch)
	batch.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	DrawReach.within(batch, reach() + chunk_size() * Grid.SIZE)
	batch.set_meta("key", key)
	batch.set_meta("decorative", true)
	if on and not ranks.is_empty():
		batch.set_meta(DialRanks.BASE, base)
		batch.set_meta(DialRanks.STARTS, ranks)
		batch.set_meta(DialRanks.FEET, feet)
	return batch

func count_shown(window: MapWindow) -> void:
	var dial: Dictionary = dial_of(window)
	if not DistanceDial.saving(dial) or not is_inside_tree():
		return
	var focus: Vector3 = window.get_meta(DialFollow.FOCUS_META, Vector3(INF, INF, INF))
	if not focus.is_finite():
		return
	var zoom: float = window.get_meta(DialFollow.ZOOM_META, 0.0)
	for node: Node3D in chunks.values():
		for child: Node in node.get_children():
			var batch := child as MultiMeshInstance3D
			if batch != null and batch.has_meta(DialRanks.STARTS):
				batch.multimesh.visible_instance_count = DialFollow.shown(dial, batch, focus, zoom)

func free_chunk(chunk: Vector2i) -> void:
	if not chunks.has(chunk):
		return
	var node: Node3D = chunks[chunk]
	for child: Node in node.get_children():
		var batch := child as MultiMeshInstance3D
		if batch != null:
			var key: String = batch.get_meta("key", "")
			var count: int = batch.multimesh.instance_count
			_totals[key] = maxi(0, int(_totals.get(key, 0)) - count)
			var family: String = family_of(key)
			_totals["all|" + family] = maxi(0, int(_totals.get("all|" + family, 0)) - count)
	chunks.erase(chunk)
	remove_child(node)
	node.queue_free()

func look_of(piece: String, tint: Color, pick: float = 0.0) -> Array:
	var spec: Dictionary = PiecePlacer.kind_row(piece)
	if spec.is_empty():
		return []
	var range_: Array = spec["height"]
	var middle: float = (float(range_[0]) + float(range_[1])) * 0.5 * CoverCodecs.LAND_DETAIL_SCALE
	var models: Array = []
	for name: String in spec.get("models", []):
		if drawable(name):
			models.append(name)
	if models.is_empty():
		for name: String in spec.get("kits", []):
			if drawable(name):
				models.append(name)
		if spec.has("kit") and drawable(str(spec["kit"])) and not spec.has("clump"):
			models.append(str(spec["kit"]))
	if not models.is_empty():
		var name: String = models[mini(int(pick * models.size()), models.size() - 1)]
		var key: String = "model|" + name
		var made: Mesh = model_mesh(name)
		if made == null:
			_meshes.erase(key)
			return []
		var own: bool = name.begins_with("lcplants_") or name.begins_with("desolation_models_")
		var per: float = float(spec.get("size", 1.0)) / middle if own else NatureKit.scale_for(name, 1.0)
		var sink: float = float(NatureKit.entry_of(name).get("sink", 0.0)) + NatureKit.base_of(name)
		return [key, "model", per, sink]
	var clump: String = spec.get("clump", "")
	if clump.is_empty() or not CoverPlan.CLUMPS.has(clump):
		return []
	var clump_spec: Dictionary = CoverPlan.CLUMPS[clump]
	var variant: int = mini(int(pick * CoverPlan.VARIANTS.size()), CoverPlan.VARIANTS.size() - 1) if clump_spec.has("low") else 0
	var tint_key: String = "%s|%.2f,%.2f,%.2f|%d" % [clump, tint.r, tint.g, tint.b, variant]
	var ckey: String = "clump|" + tint_key
	if not _meshes.has(ckey):
		_meshes[ckey] = clump_mesh(clump_spec, tint, material(), variant)
	return [ckey, "clump", float(spec.get("stand_scale", 1.0)), 0.02]

func model_mesh(name: String) -> Mesh:
	return ModelMeshes.keep(_meshes, "model|" + name, func() -> Mesh:
		var mesh: Mesh = NatureMeshes.mesh(name)
		return toned(name, mesh) if mesh != null else null)

static func drawable(name: String) -> bool:
	return NatureKit.has(name) and ResourceLoader.exists(NatureKit.path_of(name))

static func toned(name: String, mesh: Mesh) -> Mesh:
	var own_look: bool = name.begins_with("lcplants_") or name.begins_with("urgent_") or name.begins_with("desolation_models_")
	var colours: Array = [Color.WHITE, 1.0] if own_look else Palette.for_room({})
	var copy: Mesh = GpuReadback.copy(mesh)
	for surface: int in range(copy.get_surface_count()):
		var own := mesh.surface_get_material(surface) as StandardMaterial3D
		if own != null:
			copy.surface_set_material(surface, Palette.shade(own, colours[0], float(colours[1])))
	return copy

func material() -> ShaderMaterial:
	var d: Dictionary = CoverPlan.DETAIL[_tier if CoverPlan.DETAIL.has(_tier) else "normal"]
	var near: float = float(d["grass_reach"] if layer == "grass" else d["tuft_reach"]) * 0.75
	return MaterialLibrary.shaded_with(CLUTTER_SHADER, {"reach": Vector2(near, reach())})

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for clump: String in CoverPlan.CLUMPS:
		var piece := MeshInstance3D.new()
		piece.mesh = clump_mesh(CoverPlan.CLUMPS[clump], Color.WHITE, MaterialLibrary.shaded(CLUTTER_SHADER))
		drawn.append({"piece": piece})
	return drawn

static func clump_mesh(spec: Dictionary, tint: Color, mat: Material, variant: int = 0) -> ArrayMesh:
	var fine: bool = spec.has("low")
	var share: float = CoverPlan.VARIANTS[clampi(variant, 0, CoverPlan.VARIANTS.size() - 1)] if fine else 1.0
	var blades: int = maxi(roundi(int(spec["blades"]) * share), 2 if fine else 1)
	var spread: float = float(spec["spread"]) * (1.0 / sqrt(share) if fine else 1.0)
	var lean: float = float(spec["lean"])
	var round_: bool = bool(spec.get("round", false))
	var foot: Color = (spec["foot"] as Color) * tint
	var tip: Color = (spec["tip"] as Color) * tint
	var has_ear: bool = spec.has("ear")
	var ear: Color = (spec.get("ear", Color.WHITE) as Color) * tint
	var salt: int = variant * 17
	var buf: Array = [[], [], [], []]
	var heads: int = int(spec.get("heads", 0))
	var head_colours: Array = spec.get("head_colours", [Color.WHITE])
	for b: int in range(blades):
		var angle: float = (b + ValueHash.cell(b, blades + salt, 61) * 0.6) * TAU / blades
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-out.z, 0.0, out.x)
		var from: Vector3 = out * spread * 0.5 * ValueHash.cell(b, blades + salt, 62)
		var low: float = float(spec.get("low", 0.7))
		var tall: float = lerpf(low, 1.0, ValueHash.cell(b, blades + salt, 63)) * (0.6 if round_ else 1.0)
		var bend: float = lean * (lerpf(float(spec["lean_vary"]), 1.0, ValueHash.cell(b, blades + salt, 64)) if fine else 1.0)
		var top: Vector3 = from + out * bend * (1.2 if round_ else 1.0) + Vector3.UP * tall
		var wide: float = float(spec["width"]) if fine else (0.32 if round_ else float(spec.get("width", 0.07))) * maxf(spread, 0.3)
		var narrow: float = wide * (0.7 if round_ else (0.6 if has_ear else (0.08 if fine else 0.15)))
		var n: Vector3 = (top - from).cross(side).normalized()
		var c_foot: Color = foot
		var c_tip: Color = tip
		if fine:
			if ValueHash.cell(b, blades + salt, 65) < float(spec.get("dry", 0.0)):
				c_foot = (spec["dry_foot"] as Color) * tint
				c_tip = (spec["dry_tip"] as Color) * tint
			var hue: float = float(spec.get("hue", 0.0))
			var lift: float = 1.0 + (ValueHash.cell(b, blades + salt, 66) - 0.5) * hue
			var warm: float = (ValueHash.cell(b, blades + salt, 67) - 0.5) * hue * 0.5
			c_foot = Color(c_foot.r * lift * (1.0 + warm), c_foot.g * lift, c_foot.b * lift * (1.0 - warm))
			c_tip = Color(c_tip.r * lift * (1.0 + warm), c_tip.g * lift, c_tip.b * lift * (1.0 - warm))
		if fine:
			_blade(buf, from - side * wide, from + side * wide, top, n, c_foot, c_tip)
		else:
			_quad(buf, from - side * wide, from + side * wide, top - side * narrow, top + side * narrow, n, c_foot, c_tip)
		if has_ear:
			var run: Vector3 = top - from
			var low_at: Vector3 = top - run * EAR_LENGTH
			var belly: Vector3 = top - run * (EAR_LENGTH * 0.66)
			var w: float = wide * EAR_WIDTH
			var at: int = (buf[0] as Array).size()
			(buf[0] as Array).append_array([low_at, belly - side * w, belly + side * w, top])
			(buf[1] as Array).append_array([n, n, n, n])
			(buf[2] as Array).append_array([ear * 0.85, ear, ear, ear * 1.08])
			(buf[3] as Array).append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2])
		if b < roundi(heads * share + 0.49):
			var colour: Color = (head_colours[posmod(b + variant, head_colours.size())] as Color) * tint
			var r: float = float(spec.get("head_r", 0.05))
			var up := Vector3.UP
			_quad(buf, top - side * r - out * r * 0.5 + up * 0.01, top + side * r - out * r * 0.5 + up * 0.01,
				top - side * r + out * r + up * 0.03, top + side * r + out * r + up * 0.03, (out * 0.3 + up).normalized(), colour, colour)
	for l: int in range(roundi(int(spec.get("leaves", 0)) * share + 0.49)):
		var angle: float = ValueHash.cell(l, variant, 68) * TAU
		var at_l: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * spread * 0.4 * ValueHash.cell(l, variant, 69) + Vector3.UP * lerpf(0.4, 0.9, ValueHash.cell(l, variant, 70))
		var leaf: Color = (spec.get("leaf", foot) as Color) * tint * lerpf(0.9, 1.1, ValueHash.cell(l, variant, 71))
		for f: int in range(3):
			var a: float = angle + f * TAU / 3.0
			var out_f := Vector3(cos(a), 0.0, sin(a))
			var side_f := Vector3(-out_f.z, 0.0, out_f.x)
			var r: float = float(spec.get("leaf_r", 0.16))
			_quad(buf, at_l - side_f * r * 0.5, at_l + side_f * r * 0.5, at_l + out_f * r - side_f * r * 0.5 + Vector3.UP * 0.02,
				at_l + out_f * r + side_f * r * 0.5 + Vector3.UP * 0.02, Vector3.UP, leaf * 0.9, leaf)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(buf[0])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array(buf[1])
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray(buf[2])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(buf[3])
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	return mesh

static func _quad(buf: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ca: Color, cc: Color) -> void:
	var at: int = (buf[0] as Array).size()
	(buf[0] as Array).append_array([a, b, c, d])
	(buf[1] as Array).append_array([n, n, n, n])
	(buf[2] as Array).append_array([ca, ca, cc, cc])
	(buf[3] as Array).append_array([at, at + 2, at + 1, at + 1, at + 2, at + 3])

static func _blade(buf: Array, a: Vector3, b: Vector3, c: Vector3, n: Vector3, ca: Color, cc: Color) -> void:
	var at: int = (buf[0] as Array).size()
	(buf[0] as Array).append_array([a, b, c])
	(buf[1] as Array).append_array([n, n, n])
	(buf[2] as Array).append_array([ca, ca, cc])
	(buf[3] as Array).append_array([at, at + 2, at + 1])

func totals() -> Dictionary[String, int]:
	return _totals.duplicate()
