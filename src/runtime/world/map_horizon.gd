class_name MapHorizon
extends MultiMeshInstance3D

const SHADER: Shader = preload("res://src/runtime/world/shaders/horizon.gdshader")
var indices: Dictionary[String, int] = {}
var transforms: Array[Transform3D] = []
var hidden_ids: Dictionary[String, bool] = {}
var level: int = 0
var frame: StringName = MapLayout.WORLD
var tiles: MultiMeshInstance3D = DrawReach.batch(null, 1.0)
var tile_indices: Dictionary[StringName, PackedInt32Array] = {}
var tile_transforms: Array[Transform3D] = []
var hidden_tiles: Dictionary[StringName, bool] = {}
var minimum := Vector3.ZERO
var maximum := Vector3.ZERO
var full_minimum := Vector3.ZERO
var full_maximum := Vector3.ZERO
var fogged: Dictionary[String, bool] = {}
var fogged_tiles: Dictionary[StringName, bool] = {}
var _record: Dictionary = {}
var built: bool = false:
	set(value):
		built = value
		if not value:
			forget_levels()
var material := ShaderMaterial.new()
var _level_rooms: Dictionary[int, PackedStringArray] = {}
var _level_rooms_of: MapCatalogue
var _kept: Dictionary[int, Dictionary] = {}
var _kept_catalogue: MapCatalogue
var _kept_overlay: MapOverlay
var _kept_origin := Vector3i.ZERO
var _kept_version: int = -1
var _kept_layout: MapLayout
var last_snapshot_us: int = 0
var _kept_spaces: Dictionary[String, Dictionary] = {}
var _level_rooms_version: int = -1

var ground_below: MultiMeshInstance3D = DrawReach.batch(null, 1.0)
var ground_tiles: MultiMeshInstance3D = DrawReach.batch(null, 1.0)

var land_over: bool = false
var detail_revision: int = 0
var level0_builds: int = 0
var ground_version: int = 0
var _ground_digest: int = 0

func _init() -> void:
	tiles.name = "FootprintTiles"
	DrawReach.none(tiles)
	add_child(tiles)
	for node: MultiMeshInstance3D in [ground_below, ground_tiles]:
		DrawReach.none(node)
		node.visible = false
		add_child(node)
	ground_below.name = "GroundBelow"
	ground_tiles.name = "GroundTilesBelow"

func _exit_tree() -> void:
	if QuitExit.planned():
		QuitClock.mark("the distant map's jobs left running (the process ends without the free)")
		return
	jobs.drain(false)
	QuitClock.mark("the distant map's jobs drained")

func needs_rebuild_in(in_frame: StringName, in_level: int) -> bool:
	return not built or _drawn_stale or in_level != level or in_frame != frame

var _drawn_stale: bool = false

func forget_levels() -> void:
	_kept.clear()
	_kept_spaces.clear()
	drop_job()
	building = false

func drop_job() -> void:
	if not _job.is_empty() and _job.has("table"):
		jobs.bump(LEVEL_JOBS)
	_job = {}

const SPREAD_ROOMS: int = 600
const MAKE_CHUNK: int = 32
signal level_made(made_frame: StringName, made_level: int)
var _job: Dictionary = {}
var building: bool = false

var jobs := JobQueue.new()
const LEVEL_JOBS: StringName = &"level0"
var ground_jobs := GroundJobs.new()
var _table: GroundTable = null
var _table_version: int = -1
signal ground_started(table: GroundTable)
var ground_wait: Callable = Callable()
const GROUND_WAIT_USEC: int = 1500000
var meter := FrameMeter.new()
var level0_batches: int = 0
var last_batch_us: int = 0
var last_take_us: int = 0

func take_ground(input: GroundInput) -> void:
	_table = null
	_table_version = -1
	if input == null or input.table == null:
		return
	var table: GroundTable = input.table
	_table = table
	_table_version = table.layout.version
	_level_rooms.clear()
	for z: int in table.level_rooms:
		_level_rooms[z] = table.level_rooms[z].duplicate()
	_level_rooms_of = table.catalogue
	_level_rooms_version = table.layout.version
	_level_rooms_partial = false
	_ranks = table.rank_of
	_ranks_of = table.catalogue

func table_for(catalogue: MapCatalogue, in_frame: StringName, in_level: int) -> GroundTable:
	if _table == null or in_frame != MapLayout.WORLD or in_level != 0:
		return null
	if not is_same(_table.catalogue, catalogue) or not is_same(_table.layout, catalogue.layout) \
			or catalogue.layout.version != _table_version:
		return null
	return _table

func ground_table(catalogue: MapCatalogue) -> GroundTable:
	var record: Dictionary = _kept.get(0, {})
	if record.is_empty() or not record.has("kinds") or not record.has("rects") or catalogue == null:
		return null
	if record.has("table") and int(record.get("table_version", -1)) == int(record.get("ground_version", -2)):
		return record["table"]
	var indices: Dictionary = record["indices"]
	var count: int = (record["transforms"] as Array).size()
	var table := GroundTable.new()
	table.catalogue = catalogue
	table.layout = catalogue.layout
	table.version = catalogue.layout.version
	table.rects = (record["rects"] as PackedVector2Array).duplicate()
	table.colours = (record["colours"] as PackedColorArray).duplicate()
	table.kinds = (record["kinds"] as PackedByteArray).duplicate()
	table.roads = (record["roads"] as PackedColorArray).duplicate()
	table.ids.resize(count)
	table.ranks.resize(count)
	table.secret.resize(count)
	table.secret_sides.resize(count)
	var ranks: Dictionary[String, int] = room_ranks(catalogue)
	for id: String in indices:
		var slot: int = indices[id]
		table.ids[slot] = id
		table.ranks[slot] = ranks[id]
	for id: String in record["secret_roads"]:
		var slot: int = indices[id]
		table.secret[slot] = 1
		table.secret_sides[slot] = catalogue.layout.room_rows.secret_sides(id)
	table.rank_count = catalogue.room_table.size()
	table.stats = {"rooms": indices.size(), "of": "record"}
	record["table"] = table
	record["table_version"] = record.get("ground_version", 0)
	return table

func making_table() -> GroundTable:
	return _job.get("table") if not _job.is_empty() else null

func build_level(catalogue: MapCatalogue, overlay: MapOverlay, id: String, origin: Vector3i, spread: bool = false, shown: int = ROOM_LEVEL) -> void:
	meter.begin()
	build_level_now(catalogue, overlay, id, origin, spread, shown)
	meter.end()

const ROOM_LEVEL: int = -(1 << 30)

func build_level_now(catalogue: MapCatalogue, overlay: MapOverlay, id: String, origin: Vector3i, spread: bool, shown: int = ROOM_LEVEL) -> void:
	var none: Dictionary[String, MapRoomView] = {}
	sync_details(none)
	sync_spaces({})
	_drawn_stale = false
	var layout: MapLayout = catalogue.layout
	if not (is_same(catalogue, _kept_catalogue) and is_same(overlay, _kept_overlay) and origin == _kept_origin
			and layout.version == _kept_version):
		forget_levels()
		_kept_catalogue = catalogue
		_kept_overlay = overlay
		_kept_origin = origin
		_kept_version = layout.version
		_kept_layout = layout
	if layout.frame_of(id) == MapLayout.WORLD and layout.storey_of(id) > 0 and not _kept.has(0):
		var ground: PackedStringArray = rooms_on(catalogue, 0)
		if not ground.is_empty():
			build_level(catalogue, overlay, ground[0], origin)
	frame = layout.frame_of(id)
	level = layout.storey_of(id) if shown == ROOM_LEVEL else shown
	var fresh_hidden: Dictionary[String, bool] = {}
	hidden_ids = fresh_hidden
	var fresh_tiles: Dictionary[StringName, bool] = {}
	hidden_tiles = fresh_tiles
	detail_revision += 1
	building = false
	var kept: Dictionary = kept_record(frame, level)
	if not kept.is_empty():
		adopt(kept)
		built = true
		apply_discovery(catalogue)
		show_ground_below()
		return
	material.shader = SHADER
	material_override = material
	DrawReach.none(self)
	if making(frame, level):
		if spread:
			wait_for_level()
			return
		var running: Dictionary = _job
		_job = {}
		make_rooms(running, -1)
		keep_level(running)
		return
	if spread and frame == MapLayout.WORLD and not _job.is_empty() and level_rooms(catalogue, frame, level) > SPREAD_ROOMS:
		drop_job()
	var job: Dictionary = start_level(catalogue, overlay, origin, frame, level)
	if spread and frame == MapLayout.WORLD and _job.is_empty() and (job["ids"] as PackedStringArray).size() > SPREAD_ROOMS:
		_job = job
		wait_for_level()
		return
	make_rooms(job, -1)
	keep_level(job)

func level_rooms(catalogue: MapCatalogue, in_frame: StringName, in_level: int) -> int:
	if in_frame == MapLayout.WORLD:
		return rooms_on(catalogue, in_level).size()
	return space_rooms(catalogue.layout, in_frame, in_level).size()

static func space_rooms(layout: MapLayout, in_frame: StringName, in_level: int) -> PackedStringArray:
	var found: PackedStringArray = []
	for id: String in SpaceRead.members_at(layout, in_frame, in_level):
		if not layout.deathtrap(id):
			found.append(id)
	return found

func kept_record(in_frame: StringName, in_level: int) -> Dictionary:
	return _kept.get(in_level, {}) if in_frame == MapLayout.WORLD else _kept_spaces.get("%s|%d" % [in_frame, in_level], {})

func making(in_frame: StringName, in_level: int) -> bool:
	return not _job.is_empty() and _job["frame"] == in_frame and int(_job["level"]) == in_level

func making_any() -> bool:
	return not _job.is_empty()

func wait_for_level() -> void:
	building = true
	built = true
	_record = {}
	multimesh = null
	tiles.multimesh = null
	var no_indices: Dictionary[String, int] = {}
	indices = no_indices
	var no_transforms: Array[Transform3D] = []
	transforms = no_transforms
	var no_tiles: Dictionary[StringName, PackedInt32Array] = {}
	tile_indices = no_tiles
	var no_tile_transforms: Array[Transform3D] = []
	tile_transforms = no_tile_transforms
	var no_fog: Dictionary[String, bool] = {}
	fogged = no_fog
	var no_fog_tiles: Dictionary[StringName, bool] = {}
	fogged_tiles = no_fog_tiles
	minimum = Vector3.ZERO
	maximum = Vector3.ZERO
	full_minimum = Vector3.ZERO
	full_maximum = Vector3.ZERO
	show_ground_below()

func prefetch(catalogue: MapCatalogue, overlay: MapOverlay, origin: Vector3i, in_level: int) -> bool:
	if not _job.is_empty() or catalogue == null or not kept_record(MapLayout.WORLD, in_level).is_empty():
		return false
	if not (is_same(catalogue, _kept_catalogue) and is_same(overlay, _kept_overlay) and origin == _kept_origin
			and catalogue.layout.version == _kept_version) or rooms_on(catalogue, in_level).is_empty():
		return false
	_job = start_level(catalogue, overlay, origin, MapLayout.WORLD, in_level)
	return true

func make_some(until_usec: int) -> bool:
	if _job.is_empty():
		return false
	var job: Dictionary = _job
	meter.begin()
	var drawn: bool = false
	if make_rooms(job, until_usec) and not (until_usec >= 0 and waits_for_ground(job)):
		_job = {}
		drawn = job["frame"] == frame and int(job["level"]) == level and building
		keep_level(job)
		level_made.emit(job["frame"], int(job["level"]))
	meter.end()
	return drawn

func waits_for_ground(job: Dictionary) -> bool:
	if not job.has("made_at") or not ground_wait.is_valid():
		return false
	return Time.get_ticks_usec() - int(job["made_at"]) < GROUND_WAIT_USEC and bool(ground_wait.call(job["table_made"]))

func progress() -> Vector2i:
	if _job.is_empty():
		return Vector2i.ZERO
	return Vector2i(int(_job["next"]), (_job["ids"] as PackedStringArray).size())

func finish_making() -> bool:
	if not building or _job.is_empty():
		return false
	return make_some(-1)

func start_level(catalogue: MapCatalogue, overlay: MapOverlay, origin: Vector3i, in_frame: StringName, in_level: int) -> Dictionary:
	var table: GroundTable = table_for(catalogue, in_frame, in_level)
	if table != null:
		return start_batch(catalogue, overlay, origin, table)
	var ids: PackedStringArray = rooms_on(catalogue, in_level) if in_frame == MapLayout.WORLD \
		else space_rooms(catalogue.layout, in_frame, in_level)
	var job: Dictionary = {"catalogue": catalogue, "overlay": overlay, "origin": origin, "frame": in_frame, "level": in_level,
		"ids": ids, "next": 0}
	start_rooms(job)
	return job

func start_rooms(job: Dictionary) -> void:
	var ids: PackedStringArray = job["ids"]
	var made_indices: Dictionary[String, int] = {}
	for i: int in range(ids.size()):
		made_indices[ids[i]] = i
	var made_transforms: Array[Transform3D] = []
	var secret_roads: Dictionary[String, Color] = {}
	job["next"] = 0
	job["batch"] = new_batch(ids.size())
	job["indices"] = made_indices
	job["transforms"] = made_transforms
	job["secret_roads"] = secret_roads
	job["colours"] = PackedColorArray()
	job["roads"] = PackedColorArray()
	job["kinds"] = PackedByteArray()
	job["rects"] = PackedVector2Array()
	job["minimum"] = Vector3.INF
	job["maximum"] = -Vector3.INF

static func warm_drawn() -> Array[Dictionary]:
	var piece: MultiMeshInstance3D = DrawReach.batch(new_batch(1), 1.0)
	piece.material_override = MaterialLibrary.shaded(SHADER)
	return [{"piece": piece}]

static func new_batch(count: int) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	var plane := ShapeLibrary.make_plane(Vector2.ONE * Grid.SIZE)
	batch.mesh = plane
	batch.instance_count = count
	return batch

func start_batch(catalogue: MapCatalogue, overlay: MapOverlay, origin: Vector3i, table: GroundTable) -> Dictionary:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var job: Dictionary = {"catalogue": catalogue, "overlay": overlay, "origin": origin, "frame": MapLayout.WORLD, "level": 0,
		"ids": table.ids, "next": 0, "table": table,
		"fog_revision": policy.map_revision, "fog_configured_at": policy.configured_at}
	var visited: Dictionary = policy.visited.duplicate() if policy.enabled else {}
	var work: Callable = GroundTable.batch.bind(table, origin, policy.enabled, visited, policy.secrets.duplicate(true))
	var take: Callable = func(result: Variant) -> void:
		if result is Dictionary:
			job["result"] = result
	jobs.run(LEVEL_JOBS, jobs.bump(LEVEL_JOBS), ground_jobs.guarded(work), take)
	level0_batches += 1
	ground_started.emit(table)
	return job

func take_batch(job: Dictionary) -> void:
	var started: int = Time.get_ticks_usec()
	var result: Dictionary = job["result"]
	var table: GroundTable = job["table"]
	var count: int = table.ids.size()
	var batch: MultiMesh = new_batch(count)
	if count > 0:
		batch.set_instance_transform(0, Transform3D.IDENTITY)
		batch.buffer = result["buffer"]
	job["batch"] = batch
	for key: String in ["indices", "transforms", "secret_roads", "colours", "roads", "kinds", "rects", "minimum", "maximum",
			"digest"]:
		job[key] = result[key]
	job["fog"] = {"fogged": result["fogged"], "low": result["low"], "high": result["high"]}
	job["next"] = count
	job["table_made"] = table
	job["made_at"] = Time.get_ticks_usec()
	job.erase("table")
	job.erase("result")
	last_batch_us = int(result["us"])
	last_take_us = Time.get_ticks_usec() - started

func make_rooms(job: Dictionary, until_usec: int) -> bool:
	if job.has("table"):
		if not job.has("result"):
			jobs.poll()
		if not job.has("result") and until_usec < 0 and jobs.busy(LEVEL_JOBS):
			jobs.drain()
			jobs.poll(1 << 30)
		if job.has("result"):
			take_batch(job)
			return true
		if jobs.busy(LEVEL_JOBS):
			return false
		push_warning("MapHorizon: the worker's batch of level 0 came to nothing; its rooms are made on the main thread")
		job.erase("table")
		start_rooms(job)
	var catalogue: MapCatalogue = job["catalogue"]
	var overlay: MapOverlay = job["overlay"]
	var layout: MapLayout = catalogue.layout
	var origin: Vector3i = job["origin"]
	var ids: PackedStringArray = job["ids"]
	var batch: MultiMesh = job["batch"]
	var rects: PackedVector2Array = job["rects"]
	var made_transforms: Array[Transform3D] = job["transforms"]
	var secret_roads: Dictionary[String, Color] = job["secret_roads"]
	var colours: PackedColorArray = job["colours"]
	var roads: PackedColorArray = job["roads"]
	var kinds: PackedByteArray = job["kinds"]
	var low: Vector3 = job["minimum"]
	var high: Vector3 = job["maximum"]
	var i: int = int(job["next"])
	var done: bool = true
	while i < ids.size():
		if until_usec >= 0 and i % MAKE_CHUNK == 0 and i > int(job["next"]) and Time.get_ticks_usec() > until_usec:
			done = false
			break
		var key: String = ids[i]
		var rect: Rect2 = layout.rect_of(key)
		rects.append(rect.position)
		rects.append(rect.size)
		var pose: Transform3D = GroundTable.pose_of(rect, layout.storey_of(key), origin)
		made_transforms.append(pose)
		batch.set_instance_transform(i, pose)
		var half: Vector3 = GroundTable.half_extent(pose)
		var center: Vector3 = pose.origin
		low = low.min(center - half)
		high = high.max(center + half)
		var ground: Array = catalogue.layout.room_rows.tile_ground(key)
		var tint: Color = ground[0]
		var widths: Color = ground[2]
		batch.set_instance_color(i, tint)
		colours.append(tint)
		kinds.append(GroundTable.kind_code(key, int(ground[1]), layout.ground.marshiness))
		batch.set_instance_custom_data(i, widths)
		roads.append(widths)
		if ground[3]:
			secret_roads[key] = widths
		i += 1
	job["next"] = i
	job["colours"] = colours
	job["roads"] = roads
	job["kinds"] = kinds
	job["rects"] = rects
	job["minimum"] = low
	job["maximum"] = high
	return done

func keep_level(job: Dictionary) -> void:
	var catalogue: MapCatalogue = job["catalogue"]
	var made: Dictionary = make_tiles(catalogue, job["origin"], job["frame"], int(job["level"]), Vector3.INF, -Vector3.INF)
	var low: Vector3 = (job["minimum"] as Vector3).min(made["minimum"])
	var high: Vector3 = (job["maximum"] as Vector3).max(made["maximum"])
	if low == Vector3.INF:
		low = Vector3.ZERO
		high = Vector3.ZERO
	var fresh_fog: Dictionary[String, bool] = {}
	var fresh_fog_tiles: Dictionary[StringName, bool] = {}
	var record: Dictionary = {"multimesh": job["batch"], "indices": job["indices"], "transforms": job["transforms"],
		"minimum": low, "maximum": high, "full_minimum": low, "full_maximum": high,
		"tiles": made["tiles"], "tile_indices": made["tile_indices"], "tile_transforms": made["tile_transforms"],
		"secret_roads": job["secret_roads"], "fogged": fresh_fog, "fogged_tiles": fresh_fog_tiles, "fog_revision": -1,
		"low": Vector3.INF, "high": -Vector3.INF, "colours": job["colours"], "roads": job["roads"], "kinds": job["kinds"],
		"rooms_minimum": job["minimum"], "rooms_maximum": job["maximum"], "tiles_minimum": made["minimum"],
		"tiles_maximum": made["maximum"], "free": PackedInt32Array(), "rects": job["rects"]}
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	if job.has("fog"):
		var worked: Dictionary = job["fog"]
		record["fogged"] = worked["fogged"]
		if int(job["fog_configured_at"]) == policy.configured_at:
			record["low"] = worked["low"]
			record["high"] = worked["high"]
			fog_spaces(record, catalogue, (record["tile_indices"] as Dictionary).keys(), {})
			settle_corners(record, policy)
			record["fog_revision"] = int(job["fog_revision"])
	if job["frame"] == MapLayout.WORLD:
		_kept[int(job["level"])] = record
		if int(job["level"]) == 0:
			level0_builds += 1
			var digest: int = int(job["digest"]) if job.has("digest") else [job["ids"], job["colours"], job["roads"],
				job["kinds"], (job["secret_roads"] as Dictionary).keys()].hash()
			if digest != _ground_digest:
				_ground_digest = digest
				ground_version += 1
			record["ground_version"] = ground_version
			if job.has("table_made"):
				record["table"] = job["table_made"]
				record["table_version"] = ground_version
	else:
		_kept_spaces["%s|%d" % [job["frame"], job["level"]]] = record
	if job["frame"] == frame and int(job["level"]) == level:
		building = false
		built = true
		adopt(record)
		apply_discovery(catalogue)
	show_ground_below()

static func room_pose(layout: MapLayout, id: String, origin: Vector3i) -> Transform3D:
	return GroundTable.pose_of(layout.rect_of(id), layout.storey_of(id), origin)

static func known_roads(catalogue: MapCatalogue, id: String, widths: Color) -> Color:
	var known: Color = widths
	for side: int in range(4):
		if DiscoveryPolicy.of(catalogue).way_unknown(catalogue, id, BakedRooms.SIDES[side]):
			known[side] = 0.0
	return known

func adopt(record: Dictionary) -> void:
	_record = record
	indices = record["indices"]
	transforms = record["transforms"]
	multimesh = record["multimesh"]
	tiles.multimesh = record["tiles"]
	tile_indices = record["tile_indices"]
	tile_transforms = record["tile_transforms"]
	fogged = record["fogged"]
	fogged_tiles = record["fogged_tiles"]
	minimum = record["minimum"]
	maximum = record["maximum"]
	full_minimum = record["full_minimum"]
	full_maximum = record["full_maximum"]
	detail_revision += 1
	apply_land_over()

func apply_discovery(catalogue: MapCatalogue) -> void:
	if _record.is_empty() or catalogue == null:
		return
	fog(_record, catalogue, hidden_ids, hidden_tiles)
	minimum = _record["minimum"]
	maximum = _record["maximum"]

func fog(record: Dictionary, catalogue: MapCatalogue, detailed: Dictionary, detailed_tiles: Dictionary) -> void:
	if int(record["fog_revision"]) == DiscoveryPolicy.of(catalogue).map_revision:
		return
	meter.begin()
	fog_now(record, catalogue, detailed, detailed_tiles)
	meter.end()

func fog_now(record: Dictionary, catalogue: MapCatalogue, detailed: Dictionary, detailed_tiles: Dictionary) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var since: int = int(record["fog_revision"])
	record["fog_revision"] = policy.map_revision
	var batch: MultiMesh = record["multimesh"]
	var ids: Dictionary = record["indices"]
	var poses: Array = record["transforms"]
	var hidden: Dictionary = record["fogged"]
	var secret_roads: Dictionary = record["secret_roads"]
	var none := Basis.from_scale(Vector3.ONE * 0.000001)
	var owned: Dictionary = record["tile_indices"]
	var spaces: Array = []
	if since >= 0 and since >= policy.configured_at:
		var layout: MapLayout = catalogue.layout
		for change: Array in policy.changes_since(since):
			var id: String = change[2]
			spaces.append_array(HouseReach.places_told_by(catalogue, id))
			if change[1] == "visit":
				spaces.append(layout.frame_of(id))
				if hidden.has(id):
					hidden.erase(id)
					var index: int = ids[id]
					if not detailed.has(id):
						batch.set_instance_transform(index, poses[index])
					grow(record, (poses[index] as Transform3D).origin, GroundTable.half_extent(poses[index]))
			elif secret_roads.has(id):
				batch.set_instance_custom_data(int(ids[id]), known_roads(catalogue, id, secret_roads[id]))
	else:
		spaces = owned.keys()
		var low := Vector3.INF
		var high := -Vector3.INF
		if not policy.enabled and record.has("rooms_minimum"):
			for id: String in hidden.keys():
				var index: int = ids[id]
				if not detailed.has(id):
					batch.set_instance_transform(index, poses[index])
			hidden.clear()
			low = record["rooms_minimum"]
			high = record["rooms_maximum"]
		else:
			var enabled: bool = policy.enabled
			var visited: Dictionary[String, bool] = policy.visited
			var reach := Vector3(Grid.SIZE / 2.0, 0.0, Grid.SIZE / 2.0)
			for id: String in ids:
				var index: int = ids[id]
				if not enabled or visited.has(id):
					if hidden.has(id):
						hidden.erase(id)
						if not detailed.has(id):
							batch.set_instance_transform(index, poses[index])
					var shown: Transform3D = poses[index]
					var half: Vector3 = (shown.basis * reach).abs()
					low = low.min(shown.origin - half)
					high = high.max(shown.origin + half)
				elif not hidden.has(id):
					hidden[id] = true
					var pose: Transform3D = poses[index]
					pose.basis = none
					batch.set_instance_transform(index, pose)
		record["low"] = low
		record["high"] = high
		for id: String in secret_roads:
			batch.set_instance_custom_data(int(ids[id]), known_roads(catalogue, id, secret_roads[id]))
	fog_spaces(record, catalogue, spaces, detailed_tiles)
	settle_corners(record, policy)

func fog_spaces(record: Dictionary, catalogue: MapCatalogue, spaces: Array, detailed_tiles: Dictionary) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var owned: Dictionary = record["tile_indices"]
	var none := Basis.from_scale(Vector3.ONE * 0.000001)
	var tile_batch: MultiMesh = record["tiles"]
	var tile_poses: Array = record["tile_transforms"]
	var hidden_spaces: Dictionary = record["fogged_tiles"]
	for space: StringName in spaces:
		if not owned.has(space):
			continue
		var shows: bool = policy.space_drawn(catalogue, space)
		if shows:
			for index: int in owned[space]:
				var shown: Transform3D = tile_poses[index]
				grow(record, shown.origin, GroundTable.half_extent(shown))
		if shows != hidden_spaces.has(space):
			continue
		if shows:
			hidden_spaces.erase(space)
		else:
			hidden_spaces[space] = true
		for index: int in owned[space]:
			var pose: Transform3D = tile_poses[index]
			if not shows or detailed_tiles.has(space):
				pose.basis = none
			tile_batch.set_instance_transform(index, pose)

static func grow(record: Dictionary, centre: Vector3, half: Vector3) -> void:
	record["low"] = (record["low"] as Vector3).min(centre - half)
	record["high"] = (record["high"] as Vector3).max(centre + half)

func show_ground_below() -> void:
	var kept: Dictionary = _kept.get(0, {}) if frame == MapLayout.WORLD and level > 0 else {}
	ground_below.visible = not kept.is_empty()
	ground_tiles.visible = not kept.is_empty()
	if kept.is_empty():
		ground_below.multimesh = null
		ground_tiles.multimesh = null
		return
	if _kept_catalogue != null:
		fog(kept, _kept_catalogue, {}, {})
	ground_below.multimesh = kept["multimesh"]
	ground_below.material_override = material
	ground_tiles.multimesh = kept["tiles"]
	ground_tiles.material_override = material
	apply_land_over()

func set_land_over(on: bool) -> void:
	if on == land_over:
		return
	land_over = on
	apply_land_over()

func apply_land_over() -> void:
	var over_here: bool = land_over and frame == MapLayout.WORLD and level == 0
	var over_below: bool = land_over and frame == MapLayout.WORLD and level > 0
	layers = RenderLayers.UNDRAWN_LAYER if over_here else 1
	tiles.layers = RenderLayers.UNDRAWN_LAYER if over_here else 1
	ground_below.layers = RenderLayers.UNDRAWN_LAYER if over_below else 1
	ground_tiles.layers = RenderLayers.UNDRAWN_LAYER if over_below else 1

func kept_level(z: int) -> Dictionary:
	return _kept.get(z, {})

func ground_span() -> float:
	var kept: Dictionary = _kept.get(0, {})
	if kept.is_empty():
		return -1.0
	var span: Vector3 = (kept["maximum"] as Vector3) - (kept["minimum"] as Vector3)
	return maxf(span.x, span.z)

func world_ground(catalogue: MapCatalogue) -> Dictionary:
	var kept: Dictionary = _kept.get(0, {})
	if kept.is_empty():
		return {}
	if catalogue != null:
		fog(kept, catalogue, {}, {})
	return {"multimesh": kept["multimesh"], "tiles": kept["tiles"]}

func make_tiles(catalogue: MapCatalogue, origin: Vector3i, in_frame: StringName, in_level: int, low: Vector3,
		high: Vector3) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var fresh_indices: Dictionary[StringName, PackedInt32Array] = {}
	var fresh_transforms: Array[Transform3D] = []
	var spaces: Array[StringName] = []
	for space: StringName in RectIndex.spaces_in(layout, in_frame):
		var record: Dictionary = layout.space(space)
		if layout.storey_of(SpaceSchema.front_room(record)) == in_level and str(record.get("outside", "")) != "none":
			spaces.append(space)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	var plane := ShapeLibrary.make_plane(Vector2.ONE * Grid.SIZE)
	batch.mesh = plane
	var poses: Array[Transform3D] = []
	var colours: Array[Color] = []
	for space: StringName in spaces:
		var record: Dictionary = layout.space(space)
		var colour := Color(Vocab.ground_colour(str(record["terrain"])))
		var lift := Vector3(0.0, 0.03 - float(record.get("land", 0.0)), 0.0)
		var own: PackedInt32Array = []
		if record.has("cells"):
			var centre: Vector3 = record["footprint_centre"]
			for cell: Vector3i in record["cells"]:
				var middle: Vector3 = RectIndex.units(Vector3i(cell.x, cell.y, 0)) - RectIndex.units(Vector3i(origin.x, origin.y, 0))
				own.append(poses.size())
				poses.append(Transform3D(Basis.IDENTITY, Vector3(middle.x, centre.y - RectIndex.units(origin).y, middle.z) + lift))
				colours.append(colour)
		else:
			var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ZERO)
			var centre: Vector3 = (record["footprint_centre"] as Vector3) - RectIndex.units(origin) + lift
			own.append(poses.size())
			poses.append(Transform3D(Basis.from_scale(Vector3(size.x / Grid.SIZE, 1.0, size.y / Grid.SIZE)), centre))
			colours.append(colour)
		fresh_indices[space] = own
	batch.instance_count = poses.size()
	for i: int in range(poses.size()):
		var pose: Transform3D = poses[i]
		fresh_transforms.append(pose)
		batch.set_instance_transform(i, pose)
		batch.set_instance_color(i, colours[i])
		batch.set_instance_custom_data(i, Color(0, 0, 0, 0))
		var half: Vector3 = GroundTable.half_extent(pose)
		low = low.min(pose.origin - half)
		high = high.max(pose.origin + half)
	tiles.material_override = material
	return {"tiles": batch, "tile_indices": fresh_indices, "tile_transforms": fresh_transforms, "minimum": low,
		"maximum": high}

func sync_spaces(drawn: Dictionary) -> void:
	if tiles.multimesh == null:
		return
	for space: StringName in tile_indices:
		var hide: bool = drawn.has(space)
		if hide == hidden_tiles.has(space):
			continue
		for index: int in tile_indices[space]:
			var pose: Transform3D = tile_transforms[index]
			if hide or fogged_tiles.has(space):
				pose.basis = Basis.from_scale(Vector3.ONE * 0.000001)
			tiles.multimesh.set_instance_transform(index, pose)
		if hide:
			hidden_tiles[space] = true
		else:
			hidden_tiles.erase(space)
		detail_revision += 1

func rooms_on(catalogue: MapCatalogue, z: int) -> PackedStringArray:
	if not is_same(catalogue, _level_rooms_of) or catalogue.layout.version != _level_rooms_version \
			or (_level_rooms_partial and z != 0):
		_level_rooms_partial = false
		_level_rooms_of = catalogue
		_level_rooms_version = catalogue.layout.version
		_level_rooms = level_rooms_of(catalogue)
	return _level_rooms.get(z, PackedStringArray())

static func level_rooms_of(catalogue: MapCatalogue) -> Dictionary[int, PackedStringArray]:
	var layout: MapLayout = catalogue.layout
	var sorted: Dictionary[int, Array] = {}
	for candidate: String in catalogue.room_table.ids():
		if layout.frame_of(candidate) != MapLayout.WORLD or layout.deathtrap(candidate):
			continue
		if layout.storey_in_space(candidate) != 0:
			continue
		var storey: int = layout.storey_of(candidate)
		if not sorted.has(storey):
			sorted[storey] = []
		sorted[storey].append(candidate)
	var levels: Dictionary[int, PackedStringArray] = {}
	for z_level: int in sorted:
		levels[z_level] = PackedStringArray(sorted[z_level])
	return levels

var _level_rooms_partial: bool = false

func room_ranks(catalogue: MapCatalogue) -> Dictionary[String, int]:
	if not is_same(catalogue, _ranks_of) or _ranks.size() != catalogue.room_table.size():
		var ranks: Dictionary[String, int] = {}
		var rank: int = 0
		for id: String in catalogue.room_table.ids():
			ranks[id] = rank
			rank += 1
		_ranks = ranks
		_ranks_of = catalogue
	return _ranks

var _ranks: Dictionary[String, int] = {}
var _ranks_of: MapCatalogue


static func on_edge(box_low: Vector3, box_high: Vector3, low: Vector3, high: Vector3) -> bool:
	return box_low.x <= low.x or box_low.z <= low.z or box_high.x >= high.x or box_high.z >= high.z

static func settle_corners(record: Dictionary, policy: DiscoveryPolicy) -> void:
	if not policy.enabled:
		record["minimum"] = record["full_minimum"]
		record["maximum"] = record["full_maximum"]
	elif record["low"] == Vector3.INF:
		record["minimum"] = Vector3.ZERO
		record["maximum"] = Vector3.ZERO
	else:
		record["minimum"] = record["low"]
		record["maximum"] = record["high"]

func grow_level(record: Dictionary, catalogue: MapCatalogue, count: int, drawn: bool) -> void:
	var batch: MultiMesh = record["multimesh"]
	var old: int = batch.instance_count
	var stride: int = 12 + (4 if batch.use_colors else 0) + (4 if batch.use_custom_data else 0)
	var data: PackedFloat32Array = batch.buffer
	batch.instance_count = count
	if old > 0 and data.size() == old * stride:
		data.resize(count * stride)
		batch.buffer = data
		return
	var indices: Dictionary = record["indices"]
	var poses: Array = record["transforms"]
	var colours: PackedColorArray = record["colours"]
	var roads: PackedColorArray = record["roads"]
	var secret: Dictionary = record["secret_roads"]
	var hidden: Dictionary = record["fogged"]
	var none := Basis.from_scale(Vector3.ONE * 0.000001)
	for id: String in indices:
		var slot: int = indices[id]
		var pose: Transform3D = poses[slot]
		if hidden.has(id) or (drawn and hidden_ids.has(id)):
			pose.basis = none
		batch.set_instance_transform(slot, pose)
		batch.set_instance_color(slot, colours[slot])
		batch.set_instance_custom_data(slot, known_roads(catalogue, id, roads[slot]) if secret.has(id) else roads[slot])
	count_grow += 1

var count_grow: int = 0

func draws(id: String) -> bool:
	return indices.has(id) and not hidden_ids.has(id) and not fogged.has(id)

func show_pose(id: String) -> void:
	var pose: Transform3D = transforms[indices[id]]
	if not draws(id):
		pose.basis = Basis.from_scale(Vector3.ONE * 0.000001)
	multimesh.set_instance_transform(indices[id], pose)
	detail_revision += 1

func sync_details(views: Dictionary[String, MapRoomView]) -> void:
	for id: String in hidden_ids.keys():
		if not views.has(id):
			hidden_ids.erase(id)
			show_pose(id)
	for id: String in views:
		if indices.has(id) and not hidden_ids.has(id):
			hidden_ids[id] = true
			show_pose(id)

func sync_rooms(views: Dictionary[String, MapRoomView], ids: Array[String]) -> void:
	for id: String in ids:
		if not indices.has(id):
			continue
		if views.has(id) and not hidden_ids.has(id):
			hidden_ids[id] = true
			show_pose(id)
		elif not views.has(id) and hidden_ids.has(id):
			hidden_ids.erase(id)
			show_pose(id)

func set_grid(value: bool, soft: bool = false) -> void:
	material.set_shader_parameter("grid_enabled", value)
	material.set_shader_parameter("grid_soft", soft)

func set_darkness(value: float, focus: Vector3, reach: float) -> void:
	material.set_shader_parameter("darkness", value)
	material.set_shader_parameter("focus", Vector2(focus.x, focus.z))
	material.set_shader_parameter("reach", maxf(reach, 1.0))

func set_tint(value: Color) -> void:
	material.set_shader_parameter("sky_tint", Vector3(value.r, value.g, value.b))

func set_light(light: Dictionary, share: float) -> void:
	apply_light(material, light, share)

static func apply_light(target: ShaderMaterial, light: Dictionary, share: float) -> void:
	target.set_shader_parameter("lit_ambient", light["ambient"])
	target.set_shader_parameter("lit_sun", light["sun"])
	target.set_shader_parameter("lit_sun_way", light["way"])
	target.set_shader_parameter("lit_split", light["split"])
	target.set_shader_parameter("lit_share", share)
