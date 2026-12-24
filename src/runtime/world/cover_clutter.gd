extends WindowHook

const CLUTTER_SHADER: Shader = preload("res://src/runtime/world/shaders/cover_clutter.gdshader")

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
var on_workers: bool = PerformanceSwitches.live(PerformanceSwitches.PREPARE_COVER)
var _looks: Dictionary = {}
var _looks_kit: String = ""
var _levels := ChunkLevels.new()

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
	return visible and (not _wanted.is_empty() or not _stale.is_empty() or _jobs.busy(SOURCE))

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
	if visible:
		_levels.follow(window, dial_of(window))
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
			release_admitted(_progress[chunk][3])
			_progress.erase(chunk)
			_plans.erase(chunk)
			_asked.erase(chunk)

func release_admitted(counted_in: Dictionary) -> void:
	for key: String in counted_in:
		_add(key, -int(counted_in[key]))

func admit(key: String, counted_in: Dictionary) -> void:
	counted_in[key] = int(counted_in.get(key, 0)) + 1
	_add(key, 1)

func standing_of(key: String, poses: Array, budget: Dictionary, counted_in: Dictionary) -> Array:
	var on: bool = ranks_drawn(key, mesh_of(key))
	var standing: Array = []
	for entry: Array in poses:
		var custom: Color = entry[1]
		if not pose_drawn(on, custom):
			entry[2] = false
		elif entry[2]:
			standing.append(entry)
		elif has_room(budget, key, custom.r, false):
			entry[2] = true
			admit(key, counted_in)
			standing.append(entry)
	return standing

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
		var planned: Callable = plan.bind(_source, chunk, size, CoverPlan.DETAIL[_tier], dial, clear_of(window, chunk, size))
		if on_workers:
			var settle: CoverSettle = settle_of(window, chunk)
			_jobs.run(PLANS, _jobs.stamp(PLANS), func() -> Array: return settle.all(planned.call()),
				func(made: Array) -> void: _plans[key] = made)
		else:
			_jobs.run(PLANS, _jobs.stamp(PLANS), planned, func(rows: Array) -> void: _plans[key] = [rows, false, {}])
		if not threaded:
			_jobs.drain()
			_jobs.poll(1)

func clear_of(window: MapWindow, chunk: Vector2i, size: int) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	var catalogue: MapCatalogue = window.catalogue
	var has_ways: bool = catalogue != null and (catalogue.has_meta(&"way_records")
		or WorldPack.exists(MapBake.in_map(catalogue, WayRecords.NAME)))
	var swings: bool = has_ways and WayRecords.ours(catalogue)
	for i: int in range(-CLEAR_RING, size + CLEAR_RING):
		for j: int in range(-CLEAR_RING, size + CLEAR_RING):
			for room: Array in cell_open(window, Vector2i(chunk.x * size + i, chunk.y * size + j))[1]:
				var id: String = room[0]
				if seen.has(id):
					continue
				seen[id] = true
				var view: MapRoomView = window.views.get(id) as MapRoomView
				var area: ActiveArea = RoomArea.of(view) if view != null else missing_area(catalogue, id, swings)
				out.append(PiecePlacer.clear_of(under_roof(area, roofed_floor(catalogue, id)), room[1]))
	return out

static func roofed_floor(catalogue: MapCatalogue, id: String) -> Rect2:
	if catalogue == null or BakedRooms.sky(catalogue, id) != BakedRooms.ROOFED:
		return Rect2()
	var size: Vector2 = catalogue.layout.dims_of(id) * Grid.SIZE
	return walled(Rect2(-size * 0.5, size), wall_outsides(catalogue, id))

static func walled(floor_rect: Rect2, outsides: Array[float]) -> Rect2:
	var low := Vector2.ZERO
	var high := Vector2.ZERO
	for side: int in range(mini(outsides.size(), Grid.SIDES.size())):
		var normal: Vector3 = RectIndex.side_normal(side)
		var reach: float = outsides[side]
		if normal.x > 0.0:
			high.x = reach
		elif normal.x < 0.0:
			low.x = reach
		elif normal.z > 0.0:
			high.y = reach
		else:
			low.y = reach
	return Rect2(floor_rect.position - low, floor_rect.size + low + high)

static func wall_outsides(catalogue: MapCatalogue, id: String) -> Array[float]:
	var outsides: Array[float] = []
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	var scale: float = MapLayout.room_scale(catalogue.layout, id)
	for side: int in range(Grid.SIDES.size()):
		var depths: Vector2 = pieces.wall_face_depths(ways, id, side, RectIndex.side_normal(side)) if pieces != null else Vector2(-1.0, -1.0)
		outsides.append(maxf(depths.y, 0.0) * scale)
	return outsides

static func under_roof(area: ActiveArea, floor_rect: Rect2) -> ActiveArea:
	if not floor_rect.has_area():
		return area
	var out := RoofedArea.new()
	out.stand = area.stand
	out.indoor = area.indoor
	out.reach = area.reach
	out.area_rect = area.area_rect
	out.ways = area.ways
	out.swings = area.swings
	out.zone = area.zone
	out.play_scale = area.play_scale
	out.roof = floor_rect
	return out

## An area that also keeps every land piece off the floor of a roofed room, in the room's own frame.
class RoofedArea:
	extends ActiveArea
	var roof: Rect2 = Rect2()

	func clears_swing(point: Vector3, radius: float) -> bool:
		return not roof.has_point(Vector2(point.x, point.z)) and super.clears_swing(point, radius)

static func missing_area(catalogue: MapCatalogue, id: String, swings: bool) -> ActiveArea:
	var area: ActiveArea = RoomArea.plain()
	if not swings or catalogue == null or WayRecords.sides_of(catalogue, id).is_empty():
		return area
	var sides: Array[Dictionary] = BakedRooms.all_side_facts(catalogue, id)
	for side: int in range(sides.size()):
		if TypedRead.arr(sides[side], "targets").is_empty():
			continue
		area.reserve_swing(WayRecords.side_row(catalogue, id, Grid.SIDES[side]), id, side)
	return area

func cell_open(window: MapWindow, cell: Vector2i) -> Array:
	if not _cells.has(cell):
		_cells[cell] = CoverSettle.open_cell(window.catalogue.layout, claims_of(window), cell)
	return _cells[cell]

func claims_of(window: MapWindow) -> Dictionary:
	if not _claims_read:
		_claims = SpaceRead.footprints(window.catalogue.layout, MapLayout.WORLD)
		_claims_read = true
	return _claims

func paint_of(window: MapWindow) -> Array:
	var terrain: Object = window.surround.terrain
	var paint_holder: Object = terrain.get("paint") if terrain != null else null
	var paint: Image = paint_holder.get("paint") if paint_holder != null else null
	if paint == null:
		return [null, Vector2i.ZERO]
	var ways: Image = paint_holder.get("ways") if paint_holder != null else null
	if ways == null:
		return [paint, paint_holder.get("paint_origin")]
	return [paint, paint_holder.get("paint_origin"), ways]

static func within(total: int, budget: int, start: float, counted: bool, fill_share: float) -> bool:
	if counted:
		return true
	return total < (budget if start <= 0.0 else int(budget * fill_share))

func build_chunk(window: MapWindow, chunk: Vector2i, until: int = 0) -> bool:
	var plan: Array = _plans[chunk]
	var rows: Array = plan[0]
	var settled: bool = plan[1]
	var clumps: Dictionary = plan[2]
	var budget: Dictionary = budgets(dial_of(window), _tier)
	if not _progress.has(chunk):
		_progress[chunk] = [0, {}, null if settled else settle_of(window, chunk), {}]
	var progress: Array = _progress[chunk]
	var by_mesh: Dictionary = progress[1]
	var settle: CoverSettle = progress[2]
	var counted_in: Dictionary = progress[3]
	var size: int = chunk_size()
	var corner: Rect2 = CoverPlan.chunk_box(chunk, size)
	var base := Vector3(corner.position.x - _origin.x * Grid.SIZE, -_origin.z * Grid.LEVEL_HEIGHT, corner.position.y + _origin.y * Grid.SIZE)
	var drawn: Dictionary[String, bool] = {}
	var ranked: Dictionary[String, bool] = {}
	FrameBudget.begin(&"cover.rows")
	while int(progress[0]) < rows.size():
		if until > 0 and (int(progress[0]) & 31) == 0 and Time.get_ticks_usec() >= until:
			FrameBudget.end(&"cover.rows")
			return false
		var row: Array = rows[int(progress[0])]
		progress[0] = int(progress[0]) + 1
		var made: Array = row if settled else settle.settle_row(row)
		if made.is_empty():
			continue
		var key: String = made[CoverSettle.KEY]
		if not drawn.has(key):
			if key.begins_with("model|"):
				var mesh: Mesh = model_mesh(str(made[CoverSettle.MADE_OF]))
				drawn[key] = mesh != null
				if mesh == null:
					_meshes.erase(key)
				else:
					ranked[key] = ranks_drawn(key, mesh)
			else:
				if not _meshes.has(key):
					_meshes[key] = clump_made(clumps.get(key, []), made[CoverSettle.MADE_OF])
				drawn[key] = true
				ranked[key] = true
		if not drawn[key]:
			continue
		var start: float = made[CoverSettle.START]
		var counted: bool = made[CoverSettle.COUNTED]
		var custom: Color = made[CoverSettle.CUSTOM]
		var stands: bool = pose_drawn(ranked[key], custom)
		if stands and not has_room(budget, key, start, counted):
			continue
		if not by_mesh.has(key):
			by_mesh[key] = []
		by_mesh[key].append([made[CoverSettle.POSE], custom, stands])
		if stands:
			admit(key, counted_in)
	FrameBudget.end(&"cover.rows")
	_progress.erase(chunk)
	FrameBudget.begin(&"cover.batch")
	var standing: Dictionary = {}
	for key: String in by_mesh:
		standing[key] = standing_of(key, by_mesh[key], budget, counted_in)
	release_admitted(counted_in)
	var node := Node3D.new()
	node.name = "%s_%d_%d" % ["Grass" if layer == "grass" else "Cover", chunk.x, chunk.y]
	node.position = base
	for key: String in standing:
		var batch: MultiMeshInstance3D = batch_of(key, standing[key])
		node.add_child(batch)
		_add(key, batch.multimesh.instance_count)
	add_child(node)
	chunks[chunk] = node
	_levels.take(node)
	chunk_builds += 1
	var stand_ins: PackedStringArray = ModelMeshes.under(node)
	if not stand_ins.is_empty():
		node.set_meta(POSES, by_mesh)
		KitLoad.when_in(stand_ins, _renew_chunk.bind(chunk, node.get_instance_id()))
	FrameBudget.end(&"cover.batch")
	return true

func settle_of(window: MapWindow, chunk: Vector2i) -> CoverSettle:
	var size: int = chunk_size()
	var corner: Rect2 = CoverPlan.chunk_box(chunk, size)
	var paint: Array = paint_of(window)
	var known: Dictionary = {}
	for key: String in _meshes:
		known[key] = true
	return CoverSettle.new(layer, window.catalogue.layout, claims_of(window), _surface, paint, _origin,
		Vector3(corner.position.x - _origin.x * Grid.SIZE, -_origin.z * Grid.LEVEL_HEIGHT, corner.position.y + _origin.y * Grid.SIZE),
		DistanceDial.on(dial_of(window)), look_table(), known)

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

func has_room(budget: Dictionary, key: String, start: float, counted: bool) -> bool:
	var family: String = family_of(key)
	var fill_share: float = float(budget["fill_share"])
	return within(int(_totals.get(key, 0)), int(budget.get(family + "_kind", 1 << 30)), start, counted, fill_share) \
		and within(int(_totals.get("all|" + family, 0)), int(budget.get(family, 1 << 30)), start, counted, fill_share)

func rebatch(node: Node3D) -> void:
	if not node.has_meta(POSES):
		return
	var by_mesh: Dictionary = node.get_meta(POSES)
	var budget: Dictionary = budgets(dial_of(attached), _tier)
	var old: Dictionary[String, MultiMeshInstance3D] = {}
	for child: Node in node.get_children():
		var batch := child as MultiMeshInstance3D
		if batch != null:
			old[batch.get_meta("key", "")] = batch
	var admitted: Dictionary = {}
	for key: String in by_mesh:
		var standing: Array = standing_of(key, by_mesh[key], budget, admitted)
		var before: int = 0
		if old.has(key):
			before = old[key].multimesh.instance_count
			node.remove_child(old[key])
			old[key].queue_free()
		var made: MultiMeshInstance3D = batch_of(key, standing)
		node.add_child(made)
		_add(key, made.multimesh.instance_count - before - int(admitted.get(key, 0)))
	node.remove_meta(POSES)
	_levels.drop(node)
	_levels.take(node)

static func ranks_drawn(key: String, mesh: Mesh) -> bool:
	return key.begins_with("clump|") or DialRanks.palette_drawn(mesh, null)

static func pose_drawn(ranks_on: bool, custom: Color) -> bool:
	return ranks_on or custom.r <= 0.0

func _add(key: String, pieces: int) -> void:
	var family: String = "all|" + family_of(key)
	_totals[key] = int(_totals.get(key, 0)) + pieces
	_totals[family] = int(_totals.get(family, 0)) + pieces

func mesh_of(key: String) -> Mesh:
	return model_mesh(key.trim_prefix("model|")) if key.begins_with("model|") else _meshes[key]

func batch_of(key: String, poses: Array) -> MultiMeshInstance3D:
	var mesh: Mesh = mesh_of(key)
	var on: bool = ranks_drawn(key, mesh)
	var kept: Array = poses.duplicate()
	kept.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as Color).r < (b[1] as Color).r)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = on
	multi.mesh = mesh
	multi.instance_count = kept.size()
	var ranks := PackedFloat32Array()
	var base: int = 0
	var feet := AABB()
	var customs := PackedColorArray()
	for k: int in range(kept.size()):
		var pose: Transform3D = kept[k][0]
		multi.set_instance_transform(k, pose)
		feet = AABB(pose.origin, Vector3.ZERO) if k == 0 else feet.expand(pose.origin)
		if on:
			var custom: Color = kept[k][1]
			multi.set_instance_custom_data(k, custom)
			customs.append(custom)
			if custom.r > 0.0:
				ranks.append(custom.r)
			else:
				base += 1
	var batch: MultiMeshInstance3D = DrawReach.batch(multi, FarLevels.bias_of(kept.map(func(e: Array) -> Transform3D: return e[0])))
	batch.name = key.replace("|", "_")
	DrawReach.none(batch)
	batch.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	DrawReach.within(batch, reach() + chunk_size() * Grid.SIZE)
	batch.set_meta("key", key)
	batch.set_meta("decorative", true)
	if on and not ranks.is_empty():
		batch.set_meta(DialRanks.BASE, base)
		batch.set_meta(DialRanks.STARTS, ranks)
	batch.set_meta(DialRanks.FEET, feet)
	DialLevels.keep(batch, DialLevels.far_of(customs))
	return batch

func count_shown(window: MapWindow) -> void:
	var dial: Dictionary = dial_of(window)
	if not is_inside_tree():
		return
	var saving: bool = DistanceDial.saving(dial)
	var focus: Vector3 = window.get_meta(DialFollow.FOCUS_META, Vector3(INF, INF, INF))
	if not focus.is_finite():
		return
	var zoom: float = window.get_meta(DialFollow.ZOOM_META, 0.0)
	for node: Node3D in chunks.values():
		for child: Node in node.get_children():
			var batch := child as MultiMeshInstance3D
			if batch != null and batch.has_meta(DialRanks.STARTS):
				batch.multimesh.visible_instance_count = DialFollow.shown(dial, batch, focus, zoom) if saving else -1

func free_chunk(chunk: Vector2i) -> void:
	if not chunks.has(chunk):
		return
	var node: Node3D = chunks[chunk]
	for child: Node in node.get_children():
		var batch := child as MultiMeshInstance3D
		if batch != null:
			_add(batch.get_meta("key", ""), -batch.multimesh.instance_count)
	chunks.erase(chunk)
	_levels.drop(node)
	remove_child(node)
	node.queue_free()

func look_of(piece: String, tint: Color, pick: float = 0.0) -> Array:
	var look: Array = CoverSettle.look_row(look_table(), piece, tint, pick)
	if look.is_empty():
		return []
	var key: String = look[0]
	if look[1] == "model":
		if model_mesh(str(look[4])) == null:
			_meshes.erase(key)
			return []
	elif not _meshes.has(key):
		_meshes[key] = clump_made([], look[4])
	return look.slice(0, 4)

func look_table() -> Dictionary:
	var kit: String = str(GraphicsSettings.room_build()["trees"])
	if _looks.is_empty() or _looks_kit != kit:
		_looks = CoverSettle.look_table()
		_looks_kit = kit
	return _looks

func clump_made(arrays: Array, made_of: Array) -> ArrayMesh:
	var spec: Dictionary = CoverPlan.CLUMPS[str(made_of[0])]
	if arrays.is_empty():
		arrays = CoverSettle.clump_arrays(spec, made_of[1], int(made_of[2]))
	return CoverSettle.clump_wrap(arrays, material(), CoverSettle.clump_lods(spec, arrays, int(made_of[2])))

func model_mesh(name: String) -> Mesh:
	return ModelMeshes.keep(_meshes, "model|" + name, func() -> Mesh:
		var mesh: Mesh = NatureMeshes.mesh(name)
		return toned(name, mesh) if mesh != null else null)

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
		piece.mesh = CoverSettle.clump_mesh(CoverPlan.CLUMPS[clump], Color.WHITE, MaterialLibrary.shaded(CLUTTER_SHADER))
		drawn.append({"piece": piece})
	return drawn
func totals() -> Dictionary[String, int]:
	return _totals.duplicate()
