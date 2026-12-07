# tier: map
extends "res://tests/test_support.gd"

# The world's ground floor built off the main thread (docs/current/world-streaming.md, "Level 0 residency"): worker-built ==
# main-built == incremental.
#
# Since step 8 the base's whole pass is one (GroundRaster.build()), run on a worker and on the main thread alike, so
# "the worker's base is the main thread's" no longer holds two passes to each other. It holds what each is given: the
# load's table, a copy of what is discovered and the load's offsets on the worker, against the rows made of the layout
# and the distant map's record just then (WorldTerrain.level_rows()), the policy itself and the offsets asked of
# WorldTerrain.offsets_of() a road at a time on the main thread. The pass itself is held to the bytes it made before
# by tests/ground_model_fixture_smoke.gd's frozen md5s, on the fixture map (since 2026-10-04); nothing here is frozen,
# and the digests it prints of the live map are a report, as ground_model_smoke's are.
#
#   ./run.sh --headless --script tests/ground_build_smoke.gd -- --map=/path/to/arda.xml [--room=4657] [--seed=7]
#
# Without a map: GroundModel's copies of the room view's constants are the room view's.
# On the map given:
# - the table (GroundModel.GroundTable) the pipeline's ground stage makes before commit() still holds after it
#   (GroundModel.holds()) and is the table made after it; a table whose room commit() moved does not hold;
# - GroundModel.room_ground() from the overlay's data is, for every room of the map, what MapOverlay.resolve() and
#   MapPresentation.road() say (the function it took the place of, kept here);
# - the table's levels and ranks are MapHorizon.rooms_on()'s and room_ranks()';
# - a load as the game's (MapExplorer.finish_load() with the pipeline's result): the distant map makes its level 0
#   from the table on a worker and the land takes its base from another, with no base worked out on the main thread;
#   the level-0 record -- transforms, lookups, colours, kinds, roads, rectangles, corners, fog -- is the record made a
#   room at a time on the main thread, the worker's buffer is the buffer the main thread's instances make (read back
#   from the renderer where there is one, else laid out here from the record), and the land's base -- mask, grounds,
#   roads, offsets, their bookkeeping, the mask's mipmaps -- is the base worked out on the main thread, byte for byte;
# - the same with Discovery mode on, a random half of the rooms known and half of the secret doors found, with rooms
#   entered and a door found while the workers are at it (taken in a discovery at a time at the take-up);
# - a base whose input lacks some rooms' offsets (rooms taken up a room at a time since the load) has them worked out
#   on the main thread at the take-up, to the same bytes;
# - a relayout whose ground must be made whole again (a terrain's colour changed) makes its table on its own thread
#   (LayoutPipeline.Options.ground), and the level 0 and the base come from the workers again, to the main thread's.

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
	check(GroundModel.COLOURS == MapRoomView.COLORS, "GroundModel's colours are the room view's")
	# The room view's own cell size and level height are gone (they are Grid's now), so only the sides have a twin.
	check(Grid.SIDES == MapPresentation.SIDES and Grid.OFFSETS.size() == Grid.SIDES.size(), "the grid's sides are the presentation's, an offset a side")
	check(GroundRaster.MASK_TEXELS == WorldTerrainScript.MASK_TEXELS and GroundRaster.COVER_ALL == WorldTerrainScript.COVER_ALL
		and GroundRaster.FOOT_BLEND == WorldTerrainScript.FOOT_BLEND and GroundRaster.FOOTPRINT_MARK == WorldTerrainScript.FOOTPRINT_MARK
		and GroundRaster.ROOM_KIND_STEP == WorldTerrainScript.ROOM_KIND_STEP and GroundRaster.ROAD_STEP == WorldTerrainScript.ROAD_STEP
		and GroundRaster.OFFSET_ZERO == WorldTerrainScript.OFFSET_ZERO and RoadFacts.OFFSET_ZERO == WorldTerrainScript.OFFSET_ZERO,
		"GroundRaster's constants are the land's")
	var map_path: String = argument("map", "")
	if map_path.is_empty():
		print("  no --map: the ground floor is not built")
	else:
		await check_map(map_path)
	print("Ground build smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## Frames until the window and the distant map have nothing left to make.
func settle(frames: int = 4) -> void:
	for i: int in range(frames):
		await process_frame
	var waited: int = 0
	await await_frames_until(func() -> bool: return not (app.window.horizon.building or app.window.horizon.making_any() or not app.window.drawn_whole()))
	for i: int in range(2):
		await process_frame

# --- The table -------------------------------------------------------------------------------------------------------

## A table's columns, for comparing two.
func table_parts(table: GroundModel.GroundTable) -> Dictionary:
	return {"ids": table.ids, "rows": table.rows, "rects": table.rects, "colours": table.colours, "kinds": table.kinds,
		"roads": table.roads, "secret": table.secret, "secret_sides": table.secret_sides, "ranks": table.ranks,
		"rank_count": table.rank_count, "level_rooms": table.level_rooms, "rank_of": table.rank_of,
		"realised": table.realised, "realised_storey": table.realised_storey}

func same_parts(a: Dictionary, b: Dictionary) -> String:
	var differing: PackedStringArray = []
	for key: String in a:
		if not b.has(key) or a[key] != b[key]:
			differing.append(key)
	for key: String in b:
		if not a.has(key):
			differing.append(key)
	return ", ".join(differing)

## MapHorizon.room_ground() as it was before step 7: by MapOverlay.resolve() and MapPresentation.road().
static func room_ground_resolved(catalogue: MapCatalogue, overlay: MapOverlay, key: String) -> Array:
	# A natural place resolves as its land's terrain (PlaceFloor, 6e2dd559d), as resolve() and room_ground() both read it.
	var terrain: String = PlaceFloor.terrain_of(catalogue, key)
	var patch: Dictionary = overlay.resolve(catalogue, key)
	var tint := Color(str(patch.get("ground_color", MapRoomView.COLORS.get(terrain, "73796c"))))
	var widths := Color(0, 0, 0, 0)
	var secret_road: bool = false
	var exits: Dictionary = catalogue.rooms[key]["exits"]
	for side: int in range(4):
		var entry: Dictionary = exits.get(MapPresentation.SIDES[side], {})
		if entry.is_empty() or (terrain != "ROAD" and not (entry.get("flags", []) as Array).has("ROAD")):
			continue
		var road: Dictionary = MapPresentation.road(catalogue, overlay, key, MapPresentation.SIDES[side], true)
		if not road.is_empty():
			widths[side] = float(road["width"])
			secret_road = secret_road or MapPresentation.secret_door(entry)
	return [tint, int(GroundEdges.TYPES.get(terrain, 0)), widths, secret_road]

# --- The records and the bases, for comparing -------------------------------------------------------------------------

## What a level-0 record holds, but its batches.
func record_parts(record: Dictionary) -> Dictionary:
	var parts: Dictionary = {}
	for key: String in ["indices", "transforms", "colours", "roads", "kinds", "rects", "secret_roads", "minimum", "maximum",
			"full_minimum", "full_maximum", "fogged", "low", "high", "rooms_minimum", "rooms_maximum", "tiles_minimum",
			"tiles_maximum", "tile_indices", "tile_transforms", "fogged_tiles", "free"]:
		parts[key] = record.get(key)
	return parts

## The buffer the instances of a record make, laid out here: each room's transform (hidden where fogged) by rows, its
## colour, its roads as known.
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

## The land's base as it stands: the bytes' md5s and the bookkeeping itself.
func base_parts(terrain: Node3D) -> Dictionary:
	var sensitive: Array = (terrain.ways._sensitive as Dictionary).keys()
	sensitive.sort()
	return {"mask": md5(terrain.takeup.base.mask), "grounds": md5(terrain.takeup.base.grounds), "roads": md5(terrain.takeup.base.roads),
		"offsets": md5(terrain.takeup.base.offsets), "texels": terrain.takeup.base.texels, "partial": terrain.takeup.base.partial.duplicate(),
		"foot_cover": terrain.takeup.base.foot_cover.duplicate(), "ground_owner": terrain.takeup.base.ground_owner.duplicate(),
		"road_owner": terrain.takeup.base.road_owner.duplicate(), "offset_owner": terrain.takeup.base.offset_owner.duplicate(),
		"space_cells": terrain.takeup.base.space_cells.duplicate(true), "drawn_rooms": terrain.takeup.base.drawn_rooms.duplicate(),
		"drawn_spaces": terrain.takeup.base.drawn_spaces.duplicate(), "secret_painted": terrain.takeup.base.secret_painted.duplicate(),
		"space_claims": terrain.takeup._space_claims.duplicate(true), "space_watch": terrain.takeup._space_watch.duplicate(true),
		"sensitive": sensitive}

## The base worked out afresh on the main thread, from nothing kept (no offsets either), as parts.
func main_base(terrain: Node3D) -> Dictionary:
	terrain.ways._offsets_known.clear()
	terrain.ways._sensitive.clear()
	terrain.ways._offsets_key = ""
	terrain.build_mask_base(app.catalogue, app.window, true)
	terrain.settle_ground()
	return base_parts(terrain)

## The mask's chain kept is Image.generate_mipmaps()'s over the base.
func chain_holds(terrain: Node3D, what: String) -> void:
	terrain.settle_ground()
	var surface: Variant = terrain.surface
	var width: int = surface.width * WorldTerrainScript.MASK_TEXELS
	var height: int = surface.height * WorldTerrainScript.MASK_TEXELS
	var fresh := Image.create_from_data(width, height, false, Image.FORMAT_R8, terrain.takeup.base.mask)
	fresh.generate_mipmaps()
	check(terrain.takeup._mask_ready and terrain.textures._mask_image != null and md5(terrain.textures._mask_image.get_data()) == md5(fresh.get_data()),
		"%s: the mask's image holds the base with its mipmaps" % what)

## The distant map's level 0 made again on the main thread, a room at a time, as without a table; its record.
func main_record() -> Dictionary:
	var horizon: MapHorizon = app.window.horizon
	horizon._table = null
	horizon.forget_levels()
	horizon.build_level(app.catalogue, app.overlay, app.body_view.current, app.window.origin)
	var record: Dictionary = horizon.kept_level(0)
	check(not record.has("table"), "the level made a room at a time on the main thread stands on no table")
	return record

## The level 0 made again as a load makes it: from the table, on a worker, the land's base beside it. `meanwhile` is
## called while the workers are at it.
func worker_level(input: GroundModel.GroundInput, meanwhile: Callable = Callable()) -> void:
	var horizon: MapHorizon = app.window.horizon
	var terrain: Node3D = app.world_terrain
	horizon.take_ground(input)
	check(horizon._table != null, "the table handed over again holds")
	# The base kept is forgotten, so that the worker's is wanted; and the rooms noted as following a secret door, so
	# that those the worker notes can be told from the main thread's.
	terrain.takeup._mask_base_key = ""
	terrain._mask_key = ""
	terrain.takeup._base_table = null
	terrain.ways._offsets_known.clear()
	terrain.ways._sensitive.clear()
	app.window.spread_distant = true
	app.window.reload_visuals(false)
	check(horizon.building and horizon.making_table() != null, "the level 0 is being made from the table")
	if meanwhile.is_valid():
		meanwhile.call()
	await settle()

func check_map(map_path: String) -> void:
	rng.seed = int(argument("seed", "7"))
	OS.low_processor_usage_mode_sleep_usec = 0
	var opts := LayoutPipeline.Options.new()
	opts.seeding = RoomSeeding.seeded_items
	opts.ground_prep = GroundModel.prepare
	opts.ground_warm = GroundModel.warm_stage
	opts.check_edits = false
	var loader := Thread.new()
	loader.start(func() -> LayoutPipeline.LayoutResult: return LayoutPipeline.load(map_path, MapSource.stack([MapSource.OVERLAY]), opts))
	var laid: LayoutPipeline.LayoutResult = loader.wait_to_finish()
	check(laid.error.is_empty(), "the map is laid out %s" % laid.error)
	if not laid.error.is_empty():
		return
	var catalogue: MapCatalogue = laid.catalogue
	var overlay: MapOverlay = laid.overlay
	var input: GroundModel.GroundInput = laid.ground
	var table: GroundModel.GroundTable = input.table if input != null else null
	check(table != null and is_same(table.layout, laid.layout) and table.ids.size() > 1000,
		"the ground stage made the level's table on the loader thread: %s" % [input.stats if input != null else {}])
	if table == null:
		return
	var before: Dictionary = table_parts(table)
	var version: int = laid.layout.version

	# The game's own load, with the pipeline's result: commit() in finish_load().
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.initial_reference = "local:" + argument("room", "4657")
	app.startup_watch.finish_load({"catalogue": catalogue, "overlay": overlay, "map_path": map_path, "overlay_path": MapSource.OVERLAY,
		"stale": {}, "dead_positions": [], "surface": laid.surface, "laid": laid, "landmarks": LandmarkRegistry.read()})
	var horizon: MapHorizon = app.window.horizon
	var terrain: Node3D = app.world_terrain
	var layout: MapLayout = catalogue.layout
	check(app.window.active_frame == MapLayout.WORLD and layout.storey_of(app.body_view.current) == 0,
		"the game starts in the world on the ground: %s" % app.body_view.current)
	check(horizon.building and horizon.making_table() == table and horizon.tables_refused == 0,
		"the distant map makes its level 0 from the load's table (commit() counted %d changes)" % (layout.version - version))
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

	# The table after commit().
	check(GroundModel.holds(table), "the table still holds after commit()")
	var after: GroundModel.GroundTable = GroundModel.table_for(catalogue, layout, overlay)
	check(same_parts(before, table_parts(after)).is_empty(), "the table made after commit() is the table made before it: %s" %
		same_parts(before, table_parts(after)))
	var moved: GroundModel.GroundTable = GroundModel.table_for(catalogue, layout, overlay)
	moved.version = -1
	var tampered: bool = false
	for id: String in moved.realised:
		if int(moved.realised[id]) >= 0:
			moved.rects[int(moved.realised[id]) * 2] += Vector2(0.25, 0.0)
			tampered = true
			break
	if tampered:
		check(not GroundModel.holds(moved), "a table one of whose miniatures' rooms stood elsewhere does not hold")
	else:
		print("  no room of a miniature on level 0: the guard's refusal is not tried")
	var lost: GroundModel.GroundTable = GroundModel.table_for(catalogue, layout, overlay)
	lost.version = -1
	if not lost.realised.is_empty():
		lost.realised.erase(lost.realised.keys()[0])
		check(not GroundModel.holds(lost), "a table that knew other miniatures' rooms does not hold")

	# room_ground() from data, against resolve() and road(), for every room of the map.
	var wrong: PackedStringArray = []
	for id: String in catalogue.rooms:
		if GroundModel.room_ground(catalogue, overlay.data, id) != room_ground_resolved(catalogue, overlay, id):
			wrong.append(id)
	check(wrong.is_empty(), "room_ground() from the overlay's data is resolve()'s and road()'s for all %d rooms: %d differ %s" % [
		catalogue.rooms.size(), wrong.size(), wrong.slice(0, 6)])

	# The levels and the ranks, against a distant map of its own that sorts the map itself.
	var sorter := MapHorizon.new()
	var levels: Dictionary = {}
	for id: String in catalogue.rooms:
		levels[layout.storey_of(id)] = true
	var levels_same: bool = true
	for z: int in levels:
		levels_same = levels_same and sorter.rooms_on(catalogue, z) == table.level_rooms.get(z, PackedStringArray())
	check(levels_same and sorter.rooms_on(catalogue, 0) == table.ids, "the table's levels are rooms_on()'s, %d of them" % levels.size())
	check(sorter.room_ranks(catalogue) == table.rank_of, "the table's ranks are room_ranks()'")
	sorter.free()

	# Discovery mode off: the worker's record and base against the main thread's.
	await compare("Discovery off", worker_level.bind(input))

	# Discovery mode on: a random half of the rooms known, half of the secret doors found.
	var known: Dictionary = {}
	var found: Dictionary = {}
	var hidden_doors: Array = []
	var unknown: Array[String] = []
	for id: String in catalogue.rooms:
		# The room stood in is known, so that the view stays on the ground floor.
		if rng.randf() < 0.5 or id == app.body_view.current:
			known[id] = {"src": "live"}
		elif layout.frame_of(id) == MapLayout.WORLD and layout.storey_of(id) == 0:
			unknown.append(id)
		var exits: Dictionary = catalogue.rooms[id]["exits"]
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
	var policy: DiscoveryPolicy = catalogue.discovery
	check(policy.enabled and policy.visited.size() == known.size(), "Discovery mode is on with %d rooms known, %d doors found" % [
		known.size(), found.size()])
	# Rooms entered and a door found while the workers are at it.
	var meanwhile: Callable = func() -> void:
		for k: int in range(mini(12, unknown.size())):
			policy.visit(unknown[rng.randi_range(0, unknown.size() - 1)])
		for k: int in range(mini(3, hidden_doors.size())):
			var door: Array = hidden_doors[rng.randi_range(0, hidden_doors.size() - 1)]
			policy.learn(door[0], door[1])
	await compare("Discovery on", worker_level.bind(input, meanwhile))

	# The mode switched by hand (MapExplorer.toggle_discovery() says defer_base()): the base for the other mode is
	# asked of a worker from the record's rows, the base kept stays as it is until it comes, and none is worked out here.
	var builds: int = int(terrain.stats.get("mask_builds", 0))
	var takeups: int = int(terrain.stats.get("base_takeups", 0))
	var mask_before: String = md5(terrain.takeup.base.mask)
	terrain.ways._offsets_known.clear()
	terrain.ways._sensitive.clear()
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

	# A base whose input does not know some rooms' offsets: worked out on the main thread at the take-up.
	await worker_level(input)
	var record: Dictionary = horizon.kept_level(0)
	var whole: Dictionary = base_parts(terrain)
	var roads: PackedStringArray = []
	for id: String in input.offsets:
		if roads.size() < 400 and rng.randf() < 0.3:
			roads.append(id)
	var lacking: GroundRaster.BaseInput = terrain.takeup.base_input(catalogue, record["table"])
	lacking.ground = input.carried(layout, roads)
	var holder: Dictionary = {}
	var task: int = WorkerThreadPool.add_task(func() -> void: holder["result"] = GroundRaster.build(lacking))
	WorkerThreadPool.wait_for_task_completion(task)
	var result: Dictionary = holder["result"]
	var left: int = (result["base"] as GroundRaster.Base).left.size()
	check(left > 0, "a base without %d rooms' offsets leaves %d cells to the main thread" % [roads.size(), left])
	terrain.takeup._built = result
	terrain.takeup._mask_base_key = ""
	terrain._mask_key = ""
	takeups = int(terrain.stats.get("base_takeups", 0))
	terrain.update_mask(catalogue, app.window)
	terrain.settle_ground()
	check(int(terrain.stats.get("base_takeups", 0)) == takeups + 1, "the base lacking offsets is taken up")
	check(same_parts(whole, base_parts(terrain)).is_empty(), "with the offsets the main thread worked out it is the whole base: %s" %
		same_parts(whole, base_parts(terrain)))

	# A relayout that makes the ground whole again.
	await compare("a relayout, whole", relayout_whole.bind(MapSource.stack([MapSource.OVERLAY])))

## A relayout whose ground must be made whole again -- a terrain's colour changed in the overlay -- laid out on a
## thread with the ground asked for (LayoutPipeline.Options.ground), and taken up as MapExplorer.adopt_laid_out()
## takes one up: the level 0 and the base come from the workers again, from the relayout's own table.
func relayout_whole(map_overlays: Array[String]) -> void:
	var catalogue: MapCatalogue = app.catalogue
	var horizon: MapHorizon = app.window.horizon
	var terrain: Node3D = app.world_terrain
	var candidate := MapOverlay.new()
	candidate.seeding = RoomSeeding.seeded_items
	check(OverlayIO.load_files(candidate, map_overlays, catalogue), "the overlay is read again %s" % candidate.error)
	var field: Dictionary = (candidate.data["terrain"] as Dictionary).get("FIELD", {})
	field["ground_color"] = "8a7f4a"
	candidate.data["terrain"]["FIELD"] = field
	var opts := LayoutPipeline.Options.new()
	opts.share_from = catalogue.layout
	opts.check_edits = false
	# As the reload and the editor ask for it (OverlayDocument.take_overlay_laid_out(), the editor's relayout):
	# the look at what the ground kept stands for, and the table where it would be made whole again.
	var kept_layout: MapLayout = horizon.ground_layout()
	var kept_overlay: MapOverlay = horizon.ground_overlay()
	check(kept_layout != null and kept_overlay != null, "the ground kept says what it stands for")
	opts.ground_prep = GroundModel.relayout_prep(kept_layout, kept_overlay)
	var worker := Thread.new()
	worker.start(func() -> LayoutPipeline.LayoutResult: return LayoutPipeline.relayout(catalogue, candidate, opts))
	var relaid: LayoutPipeline.LayoutResult = worker.wait_to_finish()
	var relaid_ground: GroundModel.GroundInput = relaid.ground
	check(relaid_ground != null and relaid_ground.table != null, "the relayout made the ground's input on its thread: %s" % [relaid.timings])
	app.overlay = candidate
	app.window.overlay = candidate
	LayoutPipeline.commit(relaid)
	app.window.spread_distant = true
	var kept: bool = terrain.discovery.take_relayout(catalogue, candidate, app.window, relaid.ground)
	check(not kept and int(terrain.stats.get("relayout_grounds", 0)) >= 1, "the ground is not kept, and the relayout's input is taken up")
	app.window.reload_visuals(kept)
	check(horizon.building and horizon.making_table() == relaid_ground.table, "the level 0 is being made from the relayout's table")
	terrain.follow(catalogue, app.window, app.body_view.current)
	await settle()

## The level 0 and the base made by the workers (`make`, awaited), against those made on the main thread.
func compare(what: String, make: Callable) -> void:
	var horizon: MapHorizon = app.window.horizon
	var terrain: Node3D = app.world_terrain
	var catalogue: MapCatalogue = app.catalogue
	var policy: DiscoveryPolicy = catalogue.discovery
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
	# The worker's buffer, as it is made for the policy as it stands now, against the main thread's instances.
	var holder: Dictionary = {}
	var table: GroundModel.GroundTable = worker_record["table"]
	var work: Callable = GroundModel.batch.bind(table, app.window.origin, policy.enabled,
		policy.visited.duplicate() if policy.enabled else {}, policy.secrets.duplicate(true))
	var task: int = WorkerThreadPool.add_task(func() -> void: holder["result"] = work.call())
	WorkerThreadPool.wait_for_task_completion(task)
	var made: Dictionary = holder["result"]
	# The same on the main thread, a room at a time.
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
