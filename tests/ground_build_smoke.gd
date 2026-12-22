# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")

var failed: bool = false
var app: Node3D
var rng := RandomNumberGenerator.new()

func _initialize() -> void: call_deferred("run")

func argument(name: String, fallback: String) -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return fallback

static func md5(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_MD5)
	context.update(bytes)
	return context.finish().hex_encode()

func run() -> void:
	check(Grid.SIDES == MapPresentation.SIDES and Grid.OFFSETS.size() == Grid.SIDES.size(), "the grid's sides are the presentation's, an offset a side")
	check(GroundRaster.MASK_TEXELS == WorldTerrainScript.MASK_TEXELS and GroundRaster.COVER_ALL == WorldTerrainScript.COVER_ALL
		and GroundRaster.FOOT_BLEND == WorldTerrainScript.FOOT_BLEND and GroundRaster.FOOTPRINT_MARK == WorldTerrainScript.FOOTPRINT_MARK
		and GroundRaster.ROOM_KIND_STEP == WorldTerrainScript.ROOM_KIND_STEP and GroundRaster.ROAD_STEP == WorldTerrainScript.ROAD_STEP
		and GroundRaster.OFFSET_ZERO == WorldTerrainScript.OFFSET_ZERO and RoadOffsets.OFFSET_ZERO == WorldTerrainScript.OFFSET_ZERO,
		"GroundRaster's constants are the land's")
	var map_path: String = argument("map", "")
	if map_path.is_empty():
		print("  no --map: the ground floor is not built")
	else:
		await check_map(map_path)
	print("Ground build smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func settle(frames: int = 4) -> void:
	for i: int in range(frames):
		await process_frame
	var waited: int = 0
	await await_frames_until(func() -> bool: return not (app.window.horizon.building or app.window.horizon.making_any() or not app.window.drawn_whole()))
	for i: int in range(2):
		await process_frame


func same_parts(a: Dictionary, b: Dictionary) -> String:
	var differing: PackedStringArray = []
	for key: String in a:
		if not b.has(key) or a[key] != b[key]:
			differing.append(key)
	for key: String in b:
		if not a.has(key):
			differing.append(key)
	return ", ".join(differing)


func record_parts(record: Dictionary) -> Dictionary:
	var parts: Dictionary = {}
	for key: String in ["indices", "transforms", "colours", "roads", "kinds", "rects", "secret_roads", "minimum", "maximum",
			"full_minimum", "full_maximum", "fogged", "low", "high", "rooms_minimum", "rooms_maximum", "tiles_minimum",
			"tiles_maximum", "tile_indices", "tile_transforms", "fogged_tiles", "free"]:
		parts[key] = record.get(key)
	return parts

func buffer_of(record: Dictionary, catalogue: MapCatalogue) -> PackedFloat32Array:
	var indices: Dictionary = record["indices"]
	var poses: Array = record["transforms"]
	var colours: PackedColorArray = record["colours"]
	var roads: PackedColorArray = record["roads"]
	var secret: Dictionary = record["secret_roads"]
	var fogged: Dictionary = record["fogged"]
	var buffer := PackedFloat32Array()
	buffer.resize(poses.size() * 20)
	for id: String in indices:
		var slot: int = indices[id]
		var pose: Transform3D = poses[slot]
		var basis: Basis = Basis.from_scale(Vector3.ONE * 0.000001) if fogged.has(id) else pose.basis
		var widths: Color = MapHorizon.known_roads(catalogue, id, secret[id]) if secret.has(id) else roads[slot]
		var floats: Array = [basis.x.x, basis.y.x, basis.z.x, pose.origin.x, basis.x.y, basis.y.y, basis.z.y, pose.origin.y,
			basis.x.z, basis.y.z, basis.z.z, pose.origin.z, colours[slot].r, colours[slot].g, colours[slot].b, colours[slot].a,
			widths.r, widths.g, widths.b, widths.a]
		for k: int in range(20):
			buffer[slot * 20 + k] = floats[k]
	return buffer

func base_parts(terrain: Node3D) -> Dictionary:
	return {"mask": md5(terrain.takeup.base.mask), "grounds": md5(terrain.takeup.base.grounds), "roads": md5(terrain.takeup.base.roads),
		"offsets": md5(terrain.takeup.base.offsets), "texels": terrain.takeup.base.texels, "partial": terrain.takeup.base.partial.duplicate(),
		"foot_cover": terrain.takeup.base.foot_cover.duplicate(), "ground_owner": terrain.takeup.base.ground_owner.duplicate(),
		"road_owner": terrain.takeup.base.road_owner.duplicate(), "offset_owner": terrain.takeup.base.offset_owner.duplicate(),
		"space_cells": terrain.takeup.base.space_cells.duplicate(true), "drawn_rooms": terrain.takeup.base.drawn_rooms.duplicate(),
		"drawn_spaces": terrain.takeup.base.drawn_spaces.duplicate(), "secret_painted": terrain.takeup.base.secret_painted.duplicate(),
		"space_claims": terrain.takeup._space_claims.duplicate(true), "space_watch": terrain.takeup._space_watch.duplicate(true)}

func main_base(terrain: Node3D) -> Dictionary:
	terrain.ways.forget()
	terrain.build_mask_base(app.catalogue, app.window, true)
	terrain.settle_ground()
	return base_parts(terrain)

func chain_holds(terrain: Node3D, what: String) -> void:
	terrain.settle_ground()
	var surface: Variant = terrain.surface
	var width: int = surface.width * WorldTerrainScript.MASK_TEXELS
	var height: int = surface.height * WorldTerrainScript.MASK_TEXELS
	var fresh := Image.create_from_data(width, height, false, Image.FORMAT_R8, terrain.takeup.base.mask)
	fresh.generate_mipmaps()
	check(terrain.takeup._mask_ready and terrain.textures._mask_image != null and md5(terrain.textures._mask_image.get_data()) == md5(fresh.get_data()),
		"%s: the mask's image holds the base with its mipmaps" % what)

func main_record() -> Dictionary:
	var horizon: MapHorizon = app.window.horizon
	horizon._table = null
	horizon.forget_levels()
	horizon.build_level(app.catalogue, app.overlay, app.body_view.current, app.window.origin)
	var record: Dictionary = horizon.kept_level(0)
	check(not record.has("table"), "the level made a room at a time on the main thread stands on no table")
	return record

func worker_level(input: GroundInput, meanwhile: Callable = Callable()) -> void:
	var horizon: MapHorizon = app.window.horizon
	var terrain: Node3D = app.world_terrain
	horizon.take_ground(input)
	check(horizon._table != null, "the table handed over again holds")
	terrain.takeup._mask_base_key = ""
	terrain._mask_key = ""
	terrain.takeup._base_table = null
	terrain.ways.forget()
	app.window.spread_distant = true
	app.window.reload_visuals(false)
	check(horizon.building and horizon.making_table() != null, "the level 0 is being made from the table")
	if meanwhile.is_valid():
		meanwhile.call()
	await settle()

func check_map(map_path: String) -> void:
	rng.seed = int(argument("seed", "7"))
	OS.low_processor_usage_mode_sleep_usec = 0
	var opts := BakedMapLoad.Options.new()
	opts.seeding = RoomSeeding.seeded_items
	opts.ground_prep = GroundInput.of
	var loader := Thread.new()
	loader.start(func() -> BakedMapLoad.Loaded: return BakedMapLoad.open_map(map_path, opts))
	var laid: BakedMapLoad.Loaded = loader.wait_to_finish()
	check(laid.error.is_empty(), "the baked map is opened as the game opens it %s" % laid.error)
	if not laid.error.is_empty():
		return
	var catalogue: MapCatalogue = laid.catalogue
	var overlay: MapOverlay = laid.overlay
	var input: GroundInput = laid.ground as GroundInput
	var table: GroundTable = input.table if input != null else null
	check(table != null and is_same(table.layout, laid.layout) and not table.ids.is_empty(),
		"the ground stage made the level's table on the loader thread: %s" % [input.stats if input != null else {}])
	if table == null:
		return

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.initial_reference = "local:" + argument("room", "4657")
	app.startup_watch.finish_load(StartupWatch.load_result(catalogue, overlay, map_path, MapSource.OVERLAY, laid.surface, input))
	var horizon: MapHorizon = app.window.horizon
	var terrain: Node3D = app.world_terrain
	var layout: MapLayout = catalogue.layout
	check(app.window.active_frame == MapLayout.WORLD and layout.storey_of(app.body_view.current) == 0,
		"the game starts in the world on the ground: %s" % app.body_view.current)
	check(horizon.building and horizon.making_table() == table,
		"the distant map makes its level 0 from the load's table")
	check(terrain.takeup.jobs.busy(GroundTakeup.GROUND_BASE) or not terrain.takeup._built.is_empty(), "the land's base is asked of a worker beside it")
	check(not terrain.visible, "the land waits for the level")
	await settle()
	check(not horizon.building and terrain.visible and horizon.level0_batches == 1 and horizon.level0_builds == 1,
		"the level 0 came from the worker: %d batches, %d builds" % [horizon.level0_batches, horizon.level0_builds])
	check(int(terrain.stats.get("base_takeups", 0)) == 1 and int(terrain.stats.get("mask_builds", 0)) == 0,
		"the land took the worker's base up and worked none out itself: %s" % [terrain.stats])
	print("  worker times: batch %.1f ms (take-up %.2f ms), base %.1f ms (input %.2f ms, take-up %.2f ms), table %.1f ms" % [
		horizon.last_batch_us / 1000.0, horizon.last_take_us / 1000.0, terrain.stats.get("base_worker_ms", 0.0),
		terrain.stats.get("base_input_ms", 0.0), terrain.stats.get("base_takeup_ms", 0.0), table.stats.get("ms", 0.0)])

	var sorter := MapHorizon.new()
	var levels: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		levels[layout.storey_of(id)] = true
	var levels_same: bool = true
	for z: int in levels:
		levels_same = levels_same and sorter.rooms_on(catalogue, z) == table.level_rooms.get(z, PackedStringArray())
	check(levels_same and sorter.rooms_on(catalogue, 0) == table.ids, "the table's levels are rooms_on()'s, %d of them" % levels.size())
	check(sorter.room_ranks(catalogue) == table.rank_of, "the table's ranks are room_ranks()'")
	sorter.free()

	await compare("Discovery off", worker_level.bind(input))

	var known: Dictionary = {}
	var found: Dictionary = {}
	var hidden_doors: Array = []
	var unknown: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if rng.randf() < 0.5 or id == app.body_view.current:
			known[id] = {"src": "live"}
		elif layout.frame_of(id) == MapLayout.WORLD and layout.storey_of(id) == 0:
			unknown.append(id)
		var exits: Dictionary = catalogue.room_table.exits(id)
		for direction: String in exits:
			if MapPresentation.secret_door(exits[direction]):
				if rng.randf() < 0.5:
					if not found.has(id):
						found[id] = {}
					found[id][direction] = {"found": 1}
				else:
					hidden_doors.append([id, direction])
	app.knowledge.data["rooms"] = known
	app.knowledge.data["exits"] = found
	app.profile["mode"] = "explorer"
	app.discovery.refresh_discovery(true)
	await settle()
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	check(policy.enabled and policy.visited.size() == known.size(), "Discovery mode is on with %d rooms known, %d doors found" % [
		known.size(), found.size()])
	var meanwhile: Callable = func() -> void:
		for k: int in range(mini(12, unknown.size())):
			policy.visit(unknown[rng.randi_range(0, unknown.size() - 1)])
		for k: int in range(mini(3, hidden_doors.size())):
			var door: Array = hidden_doors[rng.randi_range(0, hidden_doors.size() - 1)]
			policy.learn(door[0], door[1])
	await compare("Discovery on", worker_level.bind(input, meanwhile))

	var builds: int = int(terrain.stats.get("mask_builds", 0))
	var takeups: int = int(terrain.stats.get("base_takeups", 0))
	var mask_before: String = md5(terrain.takeup.base.mask)
	terrain.ways.forget()
	terrain.defer_base()
	app.profile["mode"] = "cartographer"
	app.discovery.refresh_discovery(true)
	check(not policy.enabled and int(terrain.stats.get("base_deferred", 0)) >= 1 and int(terrain.stats.get("mask_builds", 0)) == builds
		and md5(terrain.takeup.base.mask) == mask_before and terrain.visible,
		"the mode switched off by hand: the base is asked of a worker and the one kept stays drawn: %s" % [terrain.stats.get("base_deferred", 0)])
	var waited: int = 0
	while waited < 3000 and (terrain.takeup.jobs.busy(GroundTakeup.GROUND_BASE) or not terrain.takeup._built.is_empty()):
		await process_frame
		waited += 1
	await settle()
	check(int(terrain.stats.get("base_takeups", 0)) == takeups + 1 and int(terrain.stats.get("mask_builds", 0)) == builds
		and md5(terrain.takeup.base.mask) != mask_before, "the worker's base is taken up %d frames on, none worked out here" % waited)
	chain_holds(terrain, "the mode switched by hand")
	var deferred: Dictionary = base_parts(terrain)
	var afresh: Dictionary = main_base(terrain)
	check(same_parts(deferred, afresh).is_empty(), "the base for the other mode is the one worked out here: %s" % same_parts(deferred, afresh))

	var first_builds: int = int(terrain.stats.get("mask_builds", 0))
	var first_deferred: int = int(terrain.stats.get("base_deferred", 0))
	var first_takeups: int = int(terrain.stats.get("base_takeups", 0))
	terrain.reset_mask()
	policy.seen[str(app.window.current)] = true
	policy.sight_revision += 1
	terrain.defer_base()
	terrain.update_mask(catalogue, app.window)
	check(int(terrain.stats.get("base_deferred", 0)) == first_deferred + 1 and int(terrain.stats.get("mask_builds", 0)) == first_builds,
		"first entry with no mask yet defers to the worker even with seen rooms")
	var first_wait: int = 0
	while first_wait < 3000 and (terrain.takeup.jobs.busy(GroundTakeup.GROUND_BASE) or not terrain.mask_ready()):
		await process_frame
		first_wait += 1
	await settle()
	check(int(terrain.stats.get("base_takeups", 0)) == first_takeups + 1 and terrain.mask_ready(),
		"first entry takes up the worker's mask %d frames on" % first_wait)

func compare(what: String, make: Callable) -> void:
	var horizon: MapHorizon = app.window.horizon
	var terrain: Node3D = app.world_terrain
	var catalogue: MapCatalogue = app.catalogue
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var batches: int = horizon.level0_batches
	var takeups: int = int(terrain.stats.get("base_takeups", 0))
	var builds: int = int(terrain.stats.get("mask_builds", 0))
	await make.call()
	check(horizon.level0_batches == batches + 1 and int(terrain.stats.get("base_takeups", 0)) == takeups + 1
		and int(terrain.stats.get("mask_builds", 0)) == builds, "%s: the level and the base came from the workers" % what)
	var worker_record: Dictionary = horizon.kept_level(0)
	check(worker_record.has("table") and int(worker_record["table_version"]) == int(worker_record["ground_version"]),
		"%s: the record stands on its table" % what)
	terrain.settle_ground()
	chain_holds(terrain, what + ", worker")
	var worker_parts: Dictionary = record_parts(worker_record)
	var worker_base: Dictionary = base_parts(terrain)
	var version: int = horizon.ground_version
	var holder: Dictionary = {}
	var table: GroundTable = worker_record["table"]
	var work: Callable = GroundTable.batch.bind(table, app.window.origin, policy.enabled,
		policy.visited.duplicate() if policy.enabled else {}, policy.secrets.duplicate(true))
	var task: int = WorkerThreadPool.add_task(func() -> void: holder["result"] = work.call())
	WorkerThreadPool.wait_for_task_completion(task)
	var made: Dictionary = holder["result"]
	var record: Dictionary = main_record()
	check(horizon.ground_version == version, "%s: the level made again holds the same rooms (ground_version)" % what)
	var differing: String = same_parts(worker_parts, record_parts(record))
	check(differing.is_empty(), "%s: the worker's record is the main thread's: %s" % [what, differing])
	check(made["buffer"] == buffer_of(record, catalogue), "%s: the worker's buffer is the instances' of the main thread's record (%d floats)" % [
		what, (made["buffer"] as PackedFloat32Array).size()])
	for key: String in ["transforms", "indices", "colours", "roads", "kinds", "rects", "secret_roads", "fogged"]:
		if made[key] != record[key]:
			check(false, "%s: the worker's %s is the main thread's" % [what, key])
	var read: PackedFloat32Array = (record["multimesh"] as MultiMesh).buffer
	if DisplayServer.get_name() == "headless" or read.is_empty():
		print("  %s: no renderer, the batch's buffer is not read back" % what)
	else:
		var batch: MultiMesh = MapHorizon.new_batch(table.ids.size())
		batch.set_instance_transform(0, Transform3D.IDENTITY)
		batch.buffer = made["buffer"]
		check(batch.buffer == read, "%s: read back from the renderer, the worker's buffer is the main thread's batch (%d floats)" % [
			what, read.size()])
	app.window.distant_made()
	var main_parts: Dictionary = main_base(terrain)
	chain_holds(terrain, what + ", main")
	differing = same_parts(worker_base, main_parts)
	check(differing.is_empty(), "%s: the worker's base is the main thread's: %s" % [what, differing])
	print("  %s: %d rooms, %d fogged, %d texels marked, mask %s, grounds %s, roads %s, offsets %s" % [what,
		(record["indices"] as Dictionary).size(), (record["fogged"] as Dictionary).size(), main_parts["texels"],
		str(main_parts["mask"]).left(8), str(main_parts["grounds"]).left(8), str(main_parts["roads"]).left(8),
		str(main_parts["offsets"]).left(8)])
