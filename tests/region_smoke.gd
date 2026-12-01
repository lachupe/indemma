# tier: map
extends "res://tests/test_support.gd"

# Checks the authored regional layer against the real map: that every area it contains is
# assigned a region, that a room's look is stable and varied, and that two regions of the
# same terrain actually render differently.
#
#   ./run.sh --headless --script tests/region_smoke.gd -- --map=/path/to/arda.xml
#   ./run.sh --script tests/region_smoke.gd -- --map=/path/to/arda.xml --capture

const CaptureDir = preload("res://tests/capture_dir.gd")
const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return

	var catalogue := MapCatalogue.new()
	if not catalogue.load_xml(map_path):
		check(false, catalogue.error)
		end_test(1)
		return

	var overlay := MapOverlay.new()
	check(OverlayIO.load_file(overlay, MapOverlay.REGIONS, catalogue), overlay.error)

	# Every area the map actually uses must name a region, or rooms there quietly fall back
	# to the unregioned default and the world looks uniform again.
	var areas: Dictionary[String, int] = {}
	for id: String in catalogue.rooms:
		var area: String = catalogue.field(id, "area", "")
		areas[area] = int(areas.get(area, 0)) + 1
	var unassigned: Array[String] = []
	for area: String in areas:
		if area.is_empty():
			continue
		if not overlay.data["areas"].has(area):
			unassigned.append("%s (%d rooms)" % [area, areas[area]])
	check(unassigned.is_empty(), "Areas with no region: " + ", ".join(unassigned))

	# Every named region must exist; an area pointing at a typo would resolve to nothing.
	for area: String in overlay.data["areas"]:
		var region: String = str(overlay.data["areas"][area]["region"])
		check(overlay.data["regions"].has(region), "Area %s names unknown region %s" % [area, region])

	# Coverage is bounded by the map itself: a sizeable minority of rooms carry no area
	# element at all, and nothing in the authored layer can reach them. Those fall back to
	# terrain defaults, which is correct but plain; inferring a region from their neighbours
	# is the obvious next step.
	var regioned: int = 0
	var arealess: int = 0
	for id: String in catalogue.rooms:
		if catalogue.field(id, "area", "").is_empty():
			arealess += 1
		if not overlay.region_of(catalogue, id).is_empty():
			regioned += 1
	var coverage: float = float(regioned) / float(catalogue.rooms.size())
	print("region coverage: %d/%d rooms (%.1f%%); %d rooms have no area" % [
		regioned, catalogue.rooms.size(), coverage * 100.0, arealess])
	check(regioned + arealess == catalogue.rooms.size(), "Every room that has an area has a region")
	check(coverage > 0.8, "The regional layer reaches most of the map")

	# A room keeps its look, and a wood is not all one wood.
	var forests: Array[String] = []
	for id: String in catalogue.rooms:
		if catalogue.field(id, "terrain", "") == "FOREST":
			forests.append(id)
			if forests.size() >= 400:
				break
	check(forests.size() > 50, "Enough forest rooms to sample")

	var seen: Dictionary[int, int] = {}
	for id: String in forests:
		var patch: Dictionary = overlay.resolve(catalogue, id)
		var variant: int = TerrainDressing.variant_of(catalogue, id, "FOREST", patch)
		seen[variant] = int(seen.get(variant, 0)) + 1
		check(variant == TerrainDressing.variant_of(catalogue, id, "FOREST", patch), "A room's variant is stable")
	print("forest variants: ", seen)
	check(seen.size() >= 3, "Forest rooms use several of the available looks")

	# An authored variant overrides the derived one, which is what makes a landmark room
	# possible at all.
	var forced: Dictionary = {"variant": 2}
	check(TerrainDressing.variant_of(catalogue, forests[0], "FOREST", forced) == 2, "An authored variant wins")

	# Ordinary country is one country: its regions share the terrain's ground and the country's
	# palette within a shade, and differ in what grows there. This used to demand that the Shire
	# and Mirkwood differ in ground colour through the Shire having one of its own, which is what
	# made every region a different green.
	var shire: Dictionary = overlay.data["regions"]["shire"]
	var mirkwood: Dictionary = overlay.data["regions"]["mirkwood"]
	check(shire["vegetation"] != mirkwood["vegetation"], "Regions differ in planting density")
	var special: Array[String] = ["moria", "goblin_caves", "mirkwood", "dol_guldur", "lorien"]
	for name: String in overlay.data["regions"]:
		var region: Dictionary = overlay.data["regions"][name]
		if name in special:
			check(region.has("ground_color"), "%s, a place unlike its surroundings, has a ground of its own" % name)
			continue
		check(not region.has("ground_color"), "%s is ordinary country and takes the terrain's ground" % name)
		var palette := Color(str(region.get("palette", Palette.COUNTRY.to_html())))
		var apart: float = maxf(absf(palette.r - Palette.COUNTRY.r), maxf(absf(palette.g - Palette.COUNTRY.g), absf(palette.b - Palette.COUNTRY.b)))
		check(apart <= 0.04, "%s is drawn in the country's palette within a shade (%.3f apart)" % [name, apart])
		check(absf(float(region.get("saturation", Palette.SATURATION)) - Palette.SATURATION) <= 0.05,
			"%s keeps the country's saturation within a little" % name)
	# The same terrain resolves to the same ground in two ordinary regions and to a different one
	# in a special place.
	var ground: Dictionary[String, String] = {}
	for id: String in catalogue.rooms:
		if catalogue.field(id, "terrain", "") != "FOREST":
			continue
		var region: String = overlay.region_of(catalogue, id)
		if region in ["shire", "trollshaws", "mirkwood"] and not ground.has(region):
			ground[region] = str(overlay.resolve(catalogue, id).get("ground_color", ""))
	if ground.has("shire") and ground.has("trollshaws"):
		check(ground["shire"] == ground["trollshaws"], "A wood in the Shire has the same ground as one in the Trollshaws")
	if ground.has("shire") and ground.has("mirkwood"):
		check(ground["shire"] != ground["mirkwood"], "and Mirkwood's is its own")
	print("forest ground by region: ", ground)

	# The active area (FEAT.303) is where the player, mobs and any fight between them are staged, so nothing taller than
	# ActiveArea.LOW scattered may reach onto it or a way -- including a large tree planted beside it, whose canopy intrudes.
	var active: ActiveArea = RoomArea.plain()
	check(TerrainDressing.fits(active, Vector3(6.0, 0, 6.0), 1.0), "A small object near the corner is fine")
	check(not TerrainDressing.fits(active, Vector3(6.0, 0, 6.0), 4.5), "A wide canopy at the same spot is not")
	check(not TerrainDressing.fits(active, Vector3(0.5, 0, 6.0), 0.2), "Nothing tall stands on a way")
	check(not TerrainDressing.fits(active, Vector3(2.0, 0, -1.5), 0.2), "Nothing tall stands on the active area")

	var densest: Dictionary = {"variant": 3, "tree_scale": 2.0, "vegetation": 4.0}
	# What TerrainDressing.add() promises (fits()): an instance keeps the footprint the dressing counts for it off the active area
	# and its ways, which for a piece wider than MAX_FOOTPRINT is none: it is not placed.
	var placed: int = 0
	var onto: int = 0
	for id: String in forests.slice(0, 120):
		var groups: Dictionary[String, Array] = {}
		var rng := RandomNumberGenerator.new()
		rng.seed = (OverlayKeys.stable_key(catalogue, id) + ":terrain-v1").hash()
		for i: int in range(64):
			var point := Vector3(rng.randf_range(-6.7, 6.7), 0, rng.randf_range(-6.7, 6.7))
			TerrainDressing.add(groups, "dark_canopy", point, Vector3(2.0, 3.0, 2.0), 0.0)
		for kind: String in groups:
			for placement: Transform3D in groups[kind]:
				placed += 1
				if not active.keeps_clear(placement.origin, maxf(placement.basis.get_scale().x, placement.basis.get_scale().z)):
					onto += 1
	check(placed > 0 and onto == 0, "Canopies never reach the active area or a way: %d of %d did" % [onto, placed])

	# Worked stone is set out; natural rock is not. A hall gets a colonnade, a stretch of
	# tunnel between two ends gets nothing, and a cave gets stalagmites wherever they fell.
	var hall: String = ""
	var tunnel: String = ""
	for id: String in catalogue.rooms:
		if overlay.region_of(catalogue, id) != "moria":
			continue
		var ways: int = 0
		for direction: String in Grid.SIDES:
			if MapPresentation.visible_exit(catalogue.rooms[id]["exits"].get(direction, {})):
				ways += 1
		if ways >= 3 and hall.is_empty():
			hall = id
		elif ways == 2 and tunnel.is_empty():
			tunnel = id
		if not hall.is_empty() and not tunnel.is_empty():
			break
	check(not hall.is_empty() and not tunnel.is_empty(), "Moria has both halls and plain tunnel")
	if not hall.is_empty():
		var room := MapRoomView.new()
		room.id = hall
		var columns: Array[Transform3D] = TerrainDressing.colonnade(room, catalogue)
		check(columns.size() == 4, "A hall is set out with a colonnade")
		var heights: Array[float] = []
		for placement: Transform3D in columns:
			heights.append(placement.basis.get_scale().y)
			check(TerrainDressing.fits(RoomArea.plain(), placement.origin, 1.3), "A column stands clear of the active area and the ways")
		check(heights.min() == heights.max(), "Columns of one height, because someone cut them")
		room.free()
	if not tunnel.is_empty():
		var plain := MapRoomView.new()
		plain.id = tunnel
		check(TerrainDressing.colonnade(plain, catalogue).is_empty(), "A tunnel is left plain")
		plain.free()

	# A shared wall is drawn twice: once by each room, each facing its own way, each on its
	# own side of the line. Verified on the real map with two neighbouring rooms rather than
	# by reasoning, because the geometry is easy to get backwards.
	await check_shared_wall(catalogue, map_path)

	# No street has buildings along it (the user, 2026-11-07; FEAT.116).
	check_town(catalogue, overlay)

	if "--capture" in OS.get_cmdline_user_args():
		await capture(catalogue, map_path)

	if failed:
		end_test(1)
		return
	print("PASS: region coverage, stable and varied terrain looks, distinct regional identity")
	end_test(0)

## No buildings along a town's streets (FEAT.116, the user 2026-11-07, of the cottages and the houses made for our rooms
## standing as a street's fronts: "Please remove them from all cities. They may be placed outside in the outdoor map"):
## streets of Bree, the Shire, Dunland and the Grey Havens, and Armazac's Entrance (1761, elven builders), build none.
func check_town(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var streets: Array[String] = []
	var counts: Dictionary = {}
	for id: String in catalogue.rooms:
		if catalogue.field(id, "terrain", "") != "CITY":
			continue
		var in_region: String = overlay.region_of(catalogue, id)
		if in_region in ["bree", "shire", "dunland", "grey_havens"] and int(counts.get(in_region, 0)) < 10:
			counts[in_region] = int(counts.get(in_region, 0)) + 1
			streets.append(id)
	if catalogue.rooms.has("1761"):
		streets.append("1761")
	check(not streets.is_empty(), "The map has streets in settled regions")
	var built: Array[String] = []
	for id: String in streets:
		var room := MapRoomView.new()
		room.build_map_room(catalogue, overlay, id)
		var frontage: Node3D = room.get_node_or_null("Frontage")
		if frontage != null and frontage.get_child_count() > 0:
			built.append(id)
		room.free()
	check(built.is_empty(), "No street has buildings along it (%d of %d do: %s)" % [built.size(), streets.size(), built.slice(0, 10)])

## Both sides of one boundary, measured: who builds it, who shows it, and what happens
## at the edge of the built window where there is nobody to share it with.
func check_shared_wall(catalogue: MapCatalogue, map_path: String) -> void:
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await process_frame
	app.startup_watch.begin_load(map_path, MapOverlay.REGIONS)
	# Until the load has ended (the explorer says so), not a minute on the clock: with a renderer the load takes longer and
	# the check ran on no map (FEAT.355).
	while app.loading or app.catalogue == null:
		await process_frame

	# A Moria room with a walled side whose neighbour is rendered too.
	var here: String = ""
	var side: int = -1
	for id: String in catalogue.rooms:
		if overlay_region(app, id) != "moria":
			continue
		for candidate: int in range(4):
			var beyond: Array = catalogue.cells.get(catalogue.coordinate(id) + Grid.OFFSETS[candidate], [])
			if beyond.is_empty():
				continue
			if MapPresentation.boundary(app.catalogue, app.overlay, id, candidate)["kind"] == "none":
				continue
			here = id
			side = candidate
			break
		if side >= 0:
			break
	check(side >= 0, "Found a Moria room with a walled side and a neighbour")
	if side < 0:
		app.queue_free()
		return

	var there: String = str(catalogue.cells[catalogue.coordinate(here) + Grid.OFFSETS[side]][0])
	# The capture console's goto (FEAT.355): until the room's fill has ended (rooms_ready), not forty frames.
	var console := CaptureConsole.new(app as MapExplorer, self, CaptureDir.path("region-shared-wall").get_base_dir())
	var went: Dictionary = await console.run("#goto %s" % here)
	check(bool(went["ok"]), "The console went to %s: %s" % [here, went.get("error", "")])
	check(app.window.views.has(here) and app.window.views.has(there), "Both rooms are built")
	if not (app.window.views.has(here) and app.window.views.has(there)):
		app.queue_free()
		return

	var this_room: MapRoomView = app.window.views[here]
	var that_room: MapRoomView = app.window.views[there]
	var mine: AABB = wall_extent(this_room, side)
	var theirs: AABB = wall_extent(that_room, (side + 2) % 4)
	# Both rooms build it; the window frees the copy it does not show (RoomSides.free_side(), ARCH.15).
	check((mine.size != Vector3.ZERO or this_room.freed_sides.has(side)) and (theirs.size != Vector3.ZERO or that_room.freed_sides.has((side + 2) % 4))
		and (mine.size != Vector3.ZERO or theirs.size != Vector3.ZERO), "Both rooms build the wall they share")
	# What follows is asked of the copy the window shows, from its own room.
	if mine.size == Vector3.ZERO:
		var swap: MapRoomView = this_room
		this_room = that_room
		that_room = swap
		side = (side + 2) % 4
		mine = theirs

	# Exactly one of the two copies is shown. Whether a room builds a wall and whether it
	# shows one used to be two separate rules, and where they disagreed a boundary had a
	# door frame standing in open air with no wall anywhere near it.
	var showing: int = (1 if this_room.wall_shells[side].visible else 0) \
		+ (1 if that_room.wall_shells[(side + 2) % 4].visible else 0)
	check(showing == 1, "and exactly one of the two copies is shown")

	# The pieces are carved on one side only, so the wall is a pair back to back and its
	# geometry straddles the line: half reaching into each room, a face for each.
	var normal: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
	var far: float = maxf(mine.position.dot(normal), mine.end.dot(normal))
	var near: float = minf(mine.position.dot(normal), mine.end.dot(normal))
	var half: float = Grid.SIZE / 2
	check(far > half + 0.1, "The pair reaches past the line into the room on the far side")
	check(near < half - 0.1, "and back past it into the room that built it")
	print("shared wall: spans %.2f .. %.2f along the shared normal, line at %.1f" % [near, far, half])

	# A room at the edge of the built window has neighbours that do not exist yet, and must
	# show its own wall rather than wait for one of them to show theirs. This is what the
	# build-time rule got wrong: the room it named as the owner was often never built.
	var lonely: int = 0
	for id: String in app.window.views:
		var view: MapRoomView = app.window.views[id]
		for edge: int in range(4):
			if wall_extent(view, edge).size == Vector3.ZERO:
				continue
			var built_neighbour: bool = false
			for candidate: String in catalogue.cells.get(catalogue.coordinate(id) + Grid.OFFSETS[edge], []):
				built_neighbour = built_neighbour or app.window.views.has(candidate)
			# The neighbour a wall defers to is the room the layout stands across that side, which in a space a layer
			# places (Moria by the Pandora map) is not the room MMapper's grid has there.
			for candidate: Variant in app.catalogue.layout.beside(id, edge):
				built_neighbour = built_neighbour or app.window.views.has(str(candidate))
			if built_neighbour:
				continue
			lonely += 1
			check(view.wall_shells[edge].visible,
				"A wall with no neighbour to defer to is shown: room %s side %d" % [id, edge])
	check(lonely > 0, "The built window has edges with no neighbour beyond them")
	print("edge of the window: %d walls with nothing beyond them, all shown" % lonely)
	app.queue_free()
	await process_frame

func overlay_region(app: Node3D, id: String) -> String:
	return app.overlay.region_of(app.catalogue, id) if app.catalogue != null else ""

## The room-local extent of whatever one side's wall group holds.
func wall_extent(room: MapRoomView, side: int) -> AABB:
	var box := AABB()
	var first: bool = true
	for child: Node in room.wall_groups[side].find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = child
		var local: AABB = room.global_transform.affine_inverse() * (mesh.global_transform * mesh.get_aabb())
		box = local if first else box.merge(local)
		first = false
	return box

## Renders the same kind of room in several regions, for eyeballing side by side. The
## terrain is pinned so that the comparison shows the regional difference rather than the
## difference between whatever room happened to come first in each area.
func capture(catalogue: MapCatalogue, map_path: String) -> void:
	var wanted: Array[Array] = [
		["the Shire", "FOREST"],
		["Southern Mirkwood", "FOREST"],
		["Fangorn", "FOREST"],
		["Lorien", "FOREST"],
		["the Misty Mountains", "MOUNTAINS"],
		["Moria", "TUNNEL"],
		["Moria", "CAVERN"],
		# A town and a village, because a street is where a wall is most obviously built
		# rather than cut, and the two draw on different buildings.
		["the Grey Havens", "CITY"],
		["Bree", "CITY"],
	]
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await process_frame
	app.startup_watch.begin_load(map_path, MapOverlay.REGIONS)
	# Until the load has ended (the explorer says so), not a minute on the clock: with a renderer the load takes longer and
	# the check ran on no map (FEAT.355).
	while app.loading or app.catalogue == null:
		await process_frame

	var console := CaptureConsole.new(app as MapExplorer, self, CaptureDir.path("region-shots").get_base_dir())
	await console.run("#hud hide")
	for entry: Array in wanted:
		var area: String = str(entry[0])
		var terrain: String = str(entry[1])
		var target: String = ""
		for id: String in catalogue.rooms:
			if catalogue.field(id, "area", "") == area and catalogue.field(id, "terrain", "") == terrain:
				target = id
				break
		if target.is_empty():
			print("no %s room in %s" % [terrain, area])
			continue
		# The capture console (FEAT.355): the goto waits for the room's fill, the shot for settled; nothing counts frames.
		var label: String = "%s-%s" % [area.to_lower().replace("the ", "").replace(" ", "-"), terrain.to_lower()]
		check(bool((await console.run("#goto %s" % target))["ok"]), "The console went to %s" % target)
		var shot: Dictionary = await console.run("#shot region-%s" % label)
		check(bool(shot["ok"]), "The console took region-%s: %s" % [label, shot.get("error", shot.get("path", ""))])
		print("captured %s in %s (%s, variant %d)" % [
			catalogue.rooms[target]["name"], area, terrain,
			TerrainDressing.variant_of(catalogue, target, terrain, app.overlay.resolve(catalogue, target))])
