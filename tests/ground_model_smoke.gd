# tier: nightly
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const WINDOW_RADIUS: int = 3
const SIGHT_RADIUS: int = MapWindow.EYES_REACH

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks_run += 1
	if not ok:
		failed = true
		push_error(message)

func argument(name: String, fallback: String) -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return fallback

func settle(frames: int = 4) -> void:
	for i: int in range(frames):
		await process_frame
	app.window.settle_now()
	await process_frame
	await await_frames_until(func() -> bool: return not (app.window.horizon.building or app.window.horizon.making_any() or not app.window.drawn_whole()))

static func md5(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_MD5)
	context.update(bytes)
	return context.finish().hex_encode()

func snapshot(terrain: Node3D) -> Dictionary:
	var spaces: Array = (terrain.takeup.base.space_cells as Dictionary).keys()
	spaces.sort()
	var cells: Array = []
	for space: Variant in spaces:
		cells.append([str(space), terrain.takeup.base.space_cells[space]])
	return {"mask": md5(terrain.takeup.base.mask), "grounds": md5(terrain.takeup.base.grounds), "roads": md5(terrain.takeup.base.roads),
		"offsets": md5(terrain.takeup.base.offsets), "spaces": str(cells).md5_text(), "texels": terrain.takeup.mask_texels,
		"bytes": {"mask": terrain.takeup.base.mask.duplicate(), "grounds": terrain.takeup.base.grounds.duplicate(),
			"roads": terrain.takeup.base.roads.duplicate(), "offsets": terrain.takeup.base.offsets.duplicate()}}

func differences(kept: Dictionary, fresh: Dictionary) -> String:
	var said: PackedStringArray = []
	for part: String in ["mask", "grounds", "roads", "offsets", "spaces", "texels"]:
		if kept[part] == fresh[part]:
			continue
		var line: String = part
		if (kept["bytes"] as Dictionary).has(part):
			var a: PackedByteArray = kept["bytes"][part]
			var b: PackedByteArray = fresh["bytes"][part]
			var wrong: PackedStringArray = []
			var total: int = 0
			for index: int in range(mini(a.size(), b.size())):
				if a[index] != b[index]:
					total += 1
					if wrong.size() < 6:
						wrong.append("%d: %d, fresh %d" % [index, a[index], b[index]])
			line += " (%d bytes differ: %s)" % [total, ", ".join(wrong)]
		else:
			line += " (%s, fresh %s)" % [kept[part], fresh[part]]
		said.append(line)
	return "; ".join(said)

func compare_fresh(terrain: Node3D, what: String) -> void:
	var kept: Dictionary = snapshot(terrain)
	var kept_chain: String = check_resident(terrain, what)
	terrain.ways.forget()
	terrain.build_mask_base(app.catalogue, app.window, true)
	var fresh: Dictionary = snapshot(terrain)
	var fresh_chain: String = check_resident(terrain, what + ", afresh")
	check(kept_chain == fresh_chain, "%s: the mask's chain kept is the chain of the base worked out afresh: %s, fresh %s" % [
		what, kept_chain.left(8), fresh_chain.left(8)])
	var same: bool = true
	for part: String in ["mask", "grounds", "roads", "offsets", "spaces", "texels"]:
		same = same and kept[part] == fresh[part]
	check(same, "%s: the base kept is the base worked out afresh: %s" % [what, differences(kept, fresh)])
	print("Ground model: %s, %d texels marked, mask %s (chain %s), grounds %s, roads %s, offsets %s%s" % [what, kept["texels"],
		kept["mask"].left(8), kept_chain.left(8), kept["grounds"].left(8), kept["roads"].left(8), kept["offsets"].left(8),
		"" if same else " -- DIFFERS"])


func check_resident(terrain: Node3D, what: String) -> String:
	terrain.settle_ground()
	var surface: Variant = terrain.surface
	var width: int = surface.width * WorldTerrainScript.MASK_TEXELS
	var height: int = surface.height * WorldTerrainScript.MASK_TEXELS
	var image: Image = terrain.textures._mask_image
	check(image != null and terrain.takeup._mask_ready and image.get_width() == width and image.has_mipmaps(),
		"%s: the mask's image is kept, with its mipmaps" % what)
	if image == null:
		return ""
	var fresh := Image.create_from_data(width, height, false, Image.FORMAT_R8, terrain.takeup.base.mask)
	fresh.generate_mipmaps()
	var chain: String = md5(image.get_data())
	var levels_right: bool = true
	var sizes: Array[Vector2i] = GroundRaster.mip_sizes(width, height)
	var offset: int = 0
	for level: int in range(sizes.size()):
		levels_right = levels_right and fresh.get_mipmap_offset(level) == offset
		offset += sizes[level].x * sizes[level].y
	check(levels_right and sizes.size() == fresh.get_mipmap_count() + 1 and offset == fresh.get_data().size(),
		"%s: the levels the job works out lie where generate_mipmaps() lays them (%d levels)" % [what, sizes.size()])
	check(chain == md5(fresh.get_data()), "%s: the mask's image is the base and its mipmaps: %s, generate_mipmaps() %s%s" % [
		what, chain.left(8), md5(fresh.get_data()).left(8), chain_differences(image.get_data(), fresh.get_data(), sizes)])
	var parts: Array[PackedByteArray] = [terrain.takeup.base.grounds, terrain.takeup.base.roads, terrain.takeup.base.offsets]
	for which: int in range(3):
		var kept: Image = terrain.textures._images[which]
		check(kept != null and md5(kept.get_data()) == md5(parts[which]), "%s: the image kept of %s is its bytes" % [
			what, ["the grounds", "the roads", "the offsets"][which]])
	return chain

func chain_differences(a: PackedByteArray, b: PackedByteArray, sizes: Array[Vector2i]) -> String:
	if a == b:
		return ""
	var said: PackedStringArray = []
	var offset: int = 0
	for level: int in range(sizes.size()):
		var count: int = sizes[level].x * sizes[level].y
		var wrong: int = 0
		for index: int in range(offset, mini(offset + count, mini(a.size(), b.size()))):
			wrong += 1 if a[index] != b[index] else 0
		if wrong > 0:
			said.append("level %d: %d" % [level, wrong])
		offset += count
	return " (%s; sizes %d, %d)" % [", ".join(said), a.size(), b.size()]

func made(terrain: Node3D) -> Dictionary:
	var result: Dictionary = {}
	for key: String in ["images_made", "textures_made", "mip_jobs", "mip_whole_jobs", "mask_uploads", "grounds_uploads",
			"grounds_whole", "mip_us", "takeup_us", "upload_us"]:
		result[key] = int(terrain.stats.get(key, 0))
	return result

func go(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await settle()

func run() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		failed = true
		end_test(1)
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	app.hud.menu.registry.set_developer(true)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	mem("world loaded")
	check(app.catalogue != null and app.world_terrain.surface != null and app.world_terrain.surface.loaded,
		"the map and the land are loaded")
	if app.catalogue == null or app.world_terrain.surface == null or not app.world_terrain.surface.loaded:
		end_test(1)
		return
	app.window.radius = WINDOW_RADIUS
	var catalogue: MapCatalogue = app.catalogue
	var terrain: Node3D = app.world_terrain
	var needed: Array[String] = ["1378", "1379", "116702", "117184"]
	for id: String in needed:
		check(catalogue.room_table.has(id), "the map has room %s" % id)
		if not catalogue.room_table.has(id):
			end_test(1)
			return
	await go("1378")
	check(terrain.visible and terrain.level == 0 and not terrain.takeup.base.mask.is_empty(), "the land is drawn on level 0 with its base: visible %s, level %d, frame %s" % [terrain.visible, terrain.level, app.window.active_frame])
	if argument("paths", "on") == "off":
		catalogue.layout.paths_drawn = false
		terrain.build_mask_base(catalogue, app.window, true)
		await settle()
	if argument("paths", "on") != "off":
		await paths_turned_on(terrain, catalogue)
		mem("paths")
	await storeys_and_instance(terrain)
	mem("storeys and instance")
	await discovery(terrain, catalogue)
	mem("discovery")
	await sight(terrain, catalogue)
	mem("sight")
	end_test(1 if failed else 0)

func paths_turned_on(terrain: Node3D, catalogue: MapCatalogue) -> void:
	var loaded: Dictionary = snapshot(terrain)
	check(catalogue.layout.paths_drawn, "the layout draws the paths by default")
	catalogue.layout.paths_drawn = false
	terrain.build_mask_base(catalogue, app.window, true)
	await settle()
	var before: Dictionary = snapshot(terrain)
	catalogue.layout.paths_drawn = true
	terrain.build_mask_base(catalogue, app.window, true)
	await settle()
	var after: Dictionary = snapshot(terrain)
	var base: GroundRaster.Base = terrain.takeup.base
	var cells: Dictionary[Vector2i, bool] = {}
	for row: GroundPath in base.paths:
		for cell: Vector2i in row.cells:
			cells[cell] = true
	var outside: int = 0
	var marked: int = 0
	var grounds_before: PackedByteArray = before["bytes"]["grounds"]
	for index: int in range(base.width * base.height):
		var cell := Vector2i(base.west + index % base.width, base.north - index / base.width)
		var path: bool = base.grounds[index * 4 + 3] == GroundRaster.PATH_MARK
		marked += 1 if path else 0
		var differs: bool = false
		for part: String in ["grounds", "roads", "offsets"]:
			var a: PackedByteArray = before["bytes"][part]
			var b: PackedByteArray = after["bytes"][part]
			for k: int in range(4):
				differs = differs or a[index * 4 + k] != b[index * 4 + k]
		if differs and not (path and cells.has(cell) and grounds_before[index * 4 + 3] == 0 and base.ground_owner[index] == 0):
			outside += 1
	check(after["mask"] == before["mask"], "with the paths on the mask is the same bytes: %s, before %s" % [after["mask"], before["mask"]])
	check(outside == 0 and marked > 0 and marked <= cells.size(),
		"with the paths on only the paths' free cells change, each marked as a path's: %d outside, %d marked of %d cells in %d paths" % [
			outside, marked, cells.size(), base.paths.size()])
	print("Ground model: the paths on, %d paths, %d cells marked (%d in the paths' rows)" % [base.paths.size(), marked, cells.size()])
	for part: String in ["mask", "grounds", "roads", "offsets"]:
		check(after[part] == loaded[part], "turned on again, the base's %s is the load's: %s, loaded %s" % [part, after[part], loaded[part]])

func storeys_and_instance(terrain: Node3D) -> void:
	await go("1378")
	var builds: int = int(terrain.stats.get("mask_builds", 0))
	var before: Dictionary = snapshot(terrain)
	var rebuilt_level0: int = app.window.horizon.level0_builds
	check_resident(terrain, "on 1378")
	var made_before: Dictionary = made(terrain)
	for id: String in ["1379", "1378", "1379", "1378", "116702", "117184", "116702", "117184", "116702", "1378"]:
		await go(id)
	var after: Dictionary = snapshot(terrain)
	var made_after: Dictionary = made(terrain)
	for key: String in ["images_made", "textures_made", "mip_jobs", "mask_uploads", "grounds_uploads"]:
		check(made_after[key] == made_before[key], "storeys and an instance make or hand over nothing of the ground: %s %d" % [
			key, made_after[key] - made_before[key]])
	var builds_after: int = int(terrain.stats.get("mask_builds", 0))
	check(builds_after == builds, "storeys and an instance entered and left work the base out %d times, not 0" % [builds_after - builds])
	check(before["mask"] == after["mask"] and before["grounds"] == after["grounds"] and before["roads"] == after["roads"]
		and before["offsets"] == after["offsets"], "storeys and an instance leave the base as it was: %s" % differences(before, after))
	print("Ground model: storeys 1378/1379 and Dim Cave twice, the base worked out %d times, level 0 made %d times" % [
		builds_after - builds, app.window.horizon.level0_builds - rebuilt_level0])
	var made: int = app.window.horizon.level0_builds
	var version: int = app.window.horizon.ground_version
	app.window.reload_visuals()
	await settle()
	app.world_terrain.follow(app.catalogue, app.window, app.body_view.current)
	await settle()
	var again: Dictionary = snapshot(terrain)
	check(app.window.horizon.level0_builds > made and app.window.horizon.ground_version == version
		and int(terrain.stats.get("mask_builds", 0)) == builds and again["mask"] == before["mask"]
		and again["grounds"] == before["grounds"],
		"level 0 made again with the same rooms keeps its ground and the base: made %d times, version %d to %d, base worked out %d times" % [
			app.window.horizon.level0_builds - made, version, app.window.horizon.ground_version,
			int(terrain.stats.get("mask_builds", 0)) - builds])

func discovery(terrain: Node3D, catalogue: MapCatalogue) -> void:
	await go("1378")
	var layout: MapLayout = catalogue.layout
	var rng := RandomNumberGenerator.new()
	rng.seed = int(argument("seed", "7"))
	var visits: int = int(argument("visits", "400"))
	var ground: PackedStringArray = app.window.horizon.rooms_on(catalogue, 0)
	var known: Dictionary = {"1378": {"src": "live"}}
	var unknown: Array[String] = []
	for id: String in ground:
		if rng.randf() < 0.5:
			known[id] = {"src": "live"}
		elif id != "1378":
			unknown.append(id)
	var doors: Array[String] = []
	for space: StringName in RectIndex.spaces_in(layout, MapLayout.WORLD):
		var record: Dictionary = layout.space(space)
		for id: String in [SpaceSchema.front_room(record), SpaceSchema.front_into(record)]:
			if catalogue.room_table.has(id) and not known.has(id) and not doors.has(id):
				doors.append(id)
		var members: Array = record.get("members", [])
		if not members.is_empty() and rng.randf() < 0.3:
			var member: String = str(members[rng.randi_range(0, members.size() - 1)])
			if not known.has(member) and not doors.has(member):
				doors.append(member)
	var secrets: Array[Array] = []
	for id: String in catalogue.room_table.ids():
		var exits: Dictionary = catalogue.room_table.exits(id)
		for direction: String in exits:
			if MapPresentation.secret_door(exits[direction]):
				secrets.append([id, direction])
	app.knowledge.data["rooms"] = known
	app.knowledge.data["exits"] = {}
	app.profile["mode"] = "explorer"
	app.discovery.refresh_discovery(true)
	await settle()
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	check(policy.enabled and terrain.visible and terrain.level == 0, "Discovery mode is on, the land drawn on level 0")
	var builds: int = int(terrain.stats.get("mask_builds", 0))
	var visited: int = 0
	var learned: int = 0
	var spaces_before: int = (terrain.takeup.base.drawn_spaces as Dictionary).size()
	var started: int = Time.get_ticks_usec()
	var updates: int = 0
	var most_usec: int = 0
	var most_takeup: int = 0
	terrain.settle_ground()
	var made_before: Dictionary = made(terrain)
	for step: int in range(visits):
		var roll: float = rng.randf()
		var changed: bool = false
		if roll < 0.15 and not secrets.is_empty():
			var pick: Array = secrets[rng.randi_range(0, secrets.size() - 1)]
			changed = policy.learn(str(pick[0]), str(pick[1]))
			learned += 1 if changed else 0
		else:
			var pool: Array[String] = doors if roll < 0.4 and not doors.is_empty() else unknown
			if pool.is_empty():
				continue
			var at: int = rng.randi_range(0, pool.size() - 1)
			var id: String = pool[at]
			pool.remove_at(at)
			changed = policy.visit(id)
			visited += 1 if changed else 0
		if changed and rng.randf() < 0.8:
			var one: int = Time.get_ticks_usec()
			terrain.update_mask(catalogue, app.window)
			most_usec = maxi(most_usec, Time.get_ticks_usec() - one)
			updates += 1
		if rng.randf() < 0.7:
			terrain.takeup.jobs.drain()
			var taking: int = Time.get_ticks_usec()
			terrain.takeup.jobs.poll()
			most_takeup = maxi(most_takeup, Time.get_ticks_usec() - taking)
		if step % 100 == 99:
			check_resident(terrain, "after %d steps" % (step + 1))
	terrain.update_mask(catalogue, app.window)
	terrain.settle_ground()
	var made_after: Dictionary = made(terrain)
	var jobs: int = made_after["mip_jobs"] - made_before["mip_jobs"]
	var whole: int = made_after["mip_whole_jobs"] - made_before["mip_whole_jobs"]
	check(made_after["images_made"] == made_before["images_made"] and made_after["textures_made"] == made_before["textures_made"],
		"the discoveries make no Image and no texture: %d images, %d textures" % [made_after["images_made"] - made_before["images_made"],
		made_after["textures_made"] - made_before["textures_made"]])
	check(jobs - whole > 50, "the mask's mipmaps were worked out over the tiles changed: %d jobs, %d whole" % [jobs, whole])
	print("Ground model: %d mipmap jobs (%d whole), %.1f ms on the workers, the most one take-up took %.2f ms; %d grounds' textures handed over (%d whole)" % [
		jobs, whole, (made_after["mip_us"] - made_before["mip_us"]) / 1000.0, most_takeup / 1000.0,
		made_after["grounds_uploads"] - made_before["grounds_uploads"], made_after["grounds_whole"] - made_before["grounds_whole"]])
	var spent: float = (Time.get_ticks_usec() - started) / 1000.0
	var builds_after: int = int(terrain.stats.get("mask_builds", 0))
	check(builds_after == builds, "%d rooms entered and %d secret doors found work the base out %d times, not 0" % [
		visited, learned, builds_after - builds])
	check(visited > 50 and learned > 5, "enough was discovered to try it: %d rooms, %d secret doors" % [visited, learned])
	print("Ground model: %d rooms entered, %d secret doors found, %d spaces' ways in made known, %d mask updates in %.0f ms (the most %.1f ms, the upload included)" % [
		visited, learned, (terrain.takeup.base.drawn_spaces as Dictionary).size() - spaces_before, updates, spent, most_usec / 1000.0])
	compare_fresh(terrain, "after %d discoveries taken in one at a time" % (visited + learned))
	for id: String in policy.visited:
		known[id] = {"src": "live"}
	for id: String in unknown.slice(0, 200):
		known[id] = {"src": "live"}
	var found: Dictionary = {}
	for id: String in policy.secrets:
		var ways: Dictionary = {}
		for direction: String in policy.secrets[id]:
			ways[direction] = {"found": "observed-open"}
		found[id] = ways
	app.knowledge.data["rooms"] = known
	app.knowledge.data["exits"] = found
	builds = int(terrain.stats.get("mask_builds", 0))
	app.discovery.refresh_discovery(true)
	await settle()
	check(int(terrain.stats.get("mask_builds", 0)) == builds, "the knowledge read again with more rooms known is taken in, not worked out again")
	compare_fresh(terrain, "after the knowledge was read again")
	builds = int(terrain.stats.get("mask_builds", 0))
	var takeups: int = int(terrain.stats.get("base_takeups", 0))
	app.profile["mode"] = "cartographer"
	app.discovery.refresh_discovery(true)
	await settle()
	terrain.settle_ground()
	check(int(terrain.stats.get("mask_builds", 0)) == builds and int(terrain.stats.get("base_takeups", 0)) == takeups + 1,
		"Discovery mode switched off takes one base up from a worker: %d taken up, %d worked out here" % [
			int(terrain.stats.get("base_takeups", 0)) - takeups, int(terrain.stats.get("mask_builds", 0)) - builds])
	compare_fresh(terrain, "with Discovery mode off")

func sight(terrain: Node3D, catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var rooms: Array[String] = []
	for id: String in ["117986", "119546", "1379", "1378"]:
		if catalogue.room_table.has(id):
			rooms.append(id)
	var known: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		var cell: Vector3i = layout.cell_of(id)
		var near: bool = false
		for room: String in rooms:
			var at: Vector3i = layout.cell_of(room)
			near = near or (id != room and cell.z == at.z and Vector2(cell.x - at.x, cell.y - at.y).length() <= 6.0)
		if not near:
			known[id] = {"src": "live"}
	app.knowledge.data["rooms"] = known
	app.knowledge.data["exits"] = {}
	app.profile["mode"] = "explorer"
	app.window.radius = SIGHT_RADIUS
	app.discovery.refresh_discovery(true)
	await settle()
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var looked: int = 0
	for room: String in rooms:
		if app.first_person:
			app.camera_controller.set_first_person(false)
		app.body_view.confirm_body(false)
		await go(room)
		app.body_view.confirm_body(true)
		var builds: int = int(terrain.stats.get("mask_builds", 0))
		var updates: int = int(terrain.stats.get("mask_updates", 0))
		var sights: int = int(terrain.stats.get("sight_updates", 0))
		app.camera_controller.set_first_person(true)
		await settle()
		var seen: int = policy.seen.size()
		print("Ground model: in %s's eyes %d rooms seen (%s), %d texels marked apart, level %d, rooms drawn %s" % [room, seen,
			",".join(PackedStringArray(policy.seen.keys())), (terrain.textures.sight_marks as Dictionary).size(), terrain.level,
			terrain.rooms_drawn])
		compare_sight(terrain, catalogue, "in %s's eyes" % room)
		app.fps.yaw += PI * 0.5
		app.fps.orient()
		await settle()
		app.camera_controller.set_first_person(false)
		await settle()
		check(policy.seen.is_empty() and not terrain.textures.sight_on, "back on the map from %s's eyes the rooms seen are gone: %d, on %s" % [
			room, policy.seen.size(), terrain.textures.sight_on])
		compare_sight(terrain, catalogue, "back from %s's eyes" % room)
		check(int(terrain.stats.get("mask_builds", 0)) == builds and int(terrain.stats.get("mask_updates", 0)) == updates,
			"looking out of %s's eyes and back works the base out %d times and hands the land the mask %d times, not 0" % [room,
			int(terrain.stats.get("mask_builds", 0)) - builds, int(terrain.stats.get("mask_updates", 0)) - updates])
		if seen > 0:
			looked += 1
			check(int(terrain.stats.get("sight_updates", 0)) - sights == 2, "the rooms seen from %s's eyes come and go, one update each: %d" % [
				room, int(terrain.stats.get("sight_updates", 0)) - sights])
	check(looked >= 2, "rooms not entered were seen from the eyes of %d rooms of %s" % [looked, rooms])
	app.camera_controller.set_first_person(false)
	app.body_view.confirm_body(false)
	app.window.radius = WINDOW_RADIUS
	app.profile["mode"] = "cartographer"
	app.discovery.refresh_discovery(true)
	await settle()

func compare_sight(terrain: Node3D, catalogue: MapCatalogue, what: String) -> void:
	var layout: MapLayout = catalogue.layout
	var surface: Variant = terrain.surface
	var width: int = surface.width * WorldTerrainScript.MASK_TEXELS
	var height: int = surface.height * WorldTerrainScript.MASK_TEXELS
	var drawn: bool = terrain.rooms_drawn
	var base: PackedByteArray = terrain.takeup.base.mask if drawn else terrain.empty_mask()
	var before: PackedByteArray = base.duplicate()
	var laid := GroundRaster.Base.new()
	laid.west = surface.west
	laid.north = surface.north
	laid.width = surface.width
	laid.height = surface.height
	laid.mask = before
	laid.partial = (terrain.takeup.base.partial as Dictionary).duplicate() if drawn else {}
	laid.foot_cover = terrain.takeup.base.foot_cover if drawn else {}
	for id: String in DiscoveryPolicy.of(catalogue).seen:
		if layout.frame_of(id) == MapLayout.WORLD and layout.storey_of(id) == terrain.level:
			laid.add_room_rect(layout.rect_of(id))
	var now: PackedByteArray = base.duplicate()
	var box: Vector4i = terrain.textures.sight_box
	var bytes: PackedByteArray = terrain.textures.sight_bytes
	var block: int = GroundTextures.SIGHT_BLOCK
	var added: bool = true
	var outside: int = 0
	if terrain.textures.sight_on:
		check(box.x % block == 0 and box.y % block == 0 and box.z % block == 0 and box.z == box.w
			and bytes.size() == box.z * box.w * 2, "%s: the sight box lies on the blocks: %s" % [what, box])
		for y: int in range(box.w):
			for x: int in range(box.z):
				var mark: int = bytes[(y * box.z + x) * 2]
				if mark == 0:
					continue
				var i: int = box.x + x
				var j: int = box.y + y
				if i < 0 or j < 0 or i >= width or j >= height:
					outside += 1
					continue
				if x < block or y < block or x >= box.z - block or y >= box.w - block:
					outside += 1
				added = added and bytes[(y * box.z + x) * 2 + 1] == mark - base[j * width + i]
				now[j * width + i] = mark
	var changed: int = 0
	for index: int in range(before.size()):
		if before[index] != base[index]:
			changed += 1
	check(md5(now) == md5(before) and added and outside == 0, "%s: the land sees what it saw with the rooms seen laid into its mask: %s, before %s (%d texels they change), how much right %s, %d marks on the box's rim" % [
		what, md5(now).left(8), md5(before).left(8), changed, added, outside])
	print("Ground model: %s, the land sees %s, before %s, %d texels the rooms seen change" % [what, md5(now).left(8),
		md5(before).left(8), changed])
	if not terrain.textures.sight_on:
		return
	var old := Image.create_from_data(width, height, false, Image.FORMAT_R8, before)
	old.generate_mipmaps()
	var kept := Image.create_from_data(width, height, false, Image.FORMAT_R8, base)
	kept.generate_mipmaps()
	var sight_image := Image.create_from_data(box.z, box.w, false, Image.FORMAT_RG8, bytes)
	sight_image.generate_mipmaps()
	var old_data: PackedByteArray = old.get_data()
	var kept_data: PackedByteArray = kept.get_data()
	var sight_data: PackedByteArray = sight_image.get_data()
	var worst: int = 0
	var summed: int = 0
	for level: int in [3, 4]:
		var w: int = width
		var h: int = height
		for step: int in range(level):
			w = maxi(w >> 1, 1)
			h = maxi(h >> 1, 1)
		var side: int = box.z >> level
		for my: int in range(side):
			for mx: int in range(side):
				var kx: int = box.x / (1 << level) + mx
				var ky: int = box.y / (1 << level) + my
				if kx < 0 or ky < 0 or kx >= w or ky >= h:
					continue
				var add: int = sight_data[sight_image.get_mipmap_offset(level) + (my * side + mx) * 2 + 1]
				var had: int = old_data[old.get_mipmap_offset(level) + ky * w + kx]
				var has: int = kept_data[kept.get_mipmap_offset(level) + ky * w + kx] + add
				worst = maxi(worst, absi(had - has))
				summed += add
	check(summed > 0 and worst <= 2, "%s: the calm's mipmaps with the rooms seen apart add up to theirs laid in, within %d of 255 (sight's share %d)" % [
		what, worst, summed])
	print("Ground model: %s, the calm's mipmaps 3 and 4 within %d of 255 of theirs with the rooms seen laid in" % [what, worst])



func discovery_mode(catalogue: MapCatalogue, rng: RandomNumberGenerator, on: bool) -> void:
	var known: Dictionary = {"1378": {"src": "live"}}
	if on:
		for id: String in app.window.horizon.rooms_on(catalogue, 0):
			if rng.randf() < 0.5:
				known[id] = {"src": "live"}
	app.knowledge.data["rooms"] = known
	app.knowledge.data["exits"] = {}
	app.profile["mode"] = "explorer" if on else "cartographer"
	app.discovery.refresh_discovery(true)
	await settle()
