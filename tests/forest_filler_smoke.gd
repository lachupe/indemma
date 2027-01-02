# tier: map
# world: readonly
extends "res://tests/test_support.gd"


const MapFillerScript = preload("res://src/runtime/world/map_filler.gd")
const MapSource = preload("res://tests/map_source.gd")

const DESIGN: Dictionary = {"mirkwood": 1610, "fangorn": 327, "lorien": 294, "trollshaws": 170, "old_forest": 86}
const WOODS: Array[String] = ["mirkwood", "fangorn", "lorien", "trollshaws", "old_forest"]
const GROUPS: Dictionary = {"dol_guldur": "mirkwood"}

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func run() -> void:
	await synthetic()
	var map_path: String = MapSource.require()
	if not map_path.is_empty():
		real_map(map_path)
	else:
		print("forest_filler_smoke: no --map, the made-up map alone")
	print("Forest filler smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func drawn_layers(filler: Node) -> PackedStringArray:
	var found: PackedStringArray = []
	for chunk: Vector2i in filler.chunks:
		for child: Node in filler.chunks[chunk].get_children():
			var layer := child as MultiMeshInstance3D
			if layer != null:
				found.append("%s %s %d %d %s" % [chunk, str(layer.get_meta("key", "")), layer.multimesh.instance_count, int(layer.get_meta(DialRanks.BASE, -1)), var_to_str(BatchPoses.of(layer))])
	found.sort()
	return found

func worker_done(window: MapWindow, filler: Node) -> bool:
	filler.build_near(window, MapFillerScript.ASKED_AT_ONCE)
	while filler.building():
		(filler.get("_jobs") as JobQueue).drain()
		var before: int = filler.chunk_builds
		filler.take_posed()
		filler.build_near(window, MapFillerScript.ASKED_AT_ONCE)
		if filler.chunk_builds == before:
			return false
	return true

func worker_as_at_once(window: MapWindow, filler: Node) -> void:
	var at_once: PackedStringArray = drawn_layers(filler)
	var totals: Dictionary = filler.totals()
	filler.clear_chunks()
	(filler.get("_pieces") as Dictionary).clear()
	filler.threaded = true
	filler.set_process(false)
	check(FrameBudget.shared() != null, "The window shares its frame budget")
	FrameBudget.charge(&"test", FrameBudget.shared().cap())
	var begun: int = Engine.get_process_frames()
	var finished: bool = await await_frames_until(func() -> bool: return worker_done(window, filler))
	var waited: int = Engine.get_process_frames() - begun
	filler.set_process(true)
	filler.threaded = false
	var on_worker: PackedStringArray = drawn_layers(filler)
	var differ: PackedStringArray = []
	for line: String in on_worker:
		if not at_once.has(line) and differ.size() < 3:
			differ.append("worker: " + line.left(300))
	for line: String in at_once:
		if not on_worker.has(line) and differ.size() < 6:
			differ.append("at once: " + line.left(300))
	check(finished, "The worker's chunks are all taken up: %d frames, still building %s" % [waited, filler.building()])
	check(waited > 0 and on_worker == at_once and filler.totals() == totals,
		"Chunks posed on a worker are the chunks built at once: %d frames, %d layers (%d on the worker), %s vs %s; first differences %s" % [
			waited, at_once.size(), on_worker.size(), filler.totals(), totals, differ])

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func shipped_regions() -> Dictionary:
	var layer: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/regions.json"))
	return (layer as Dictionary).get("regions", {}) if layer is Dictionary else {}

func synthetic() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	overlay.data["regions"] = shipped_regions()
	check((overlay.data["regions"] as Dictionary).get("fangorn", {}).get("filler") is Dictionary, "Fangorn has a filler block")
	var rooms: Dictionary[Vector2i, String] = {}
	for y: int in range(6):
		for x: int in range(6):
			var id: String = "%d" % (1 + x + y * 6)
			add_room(map, id, Vector3i(x, y, 0), "FOREST")
			overlay.set_room_entry(id, {"region": "fangorn"})
			rooms[Vector2i(x, y)] = id
	add_room(map, "100", Vector3i(9, 2, 0), "FIELD")
	rooms[Vector2i(9, 2)] = "100"
	add_room(map, "101", Vector3i(2, -3, 0), "ROAD")
	rooms[Vector2i(2, -3)] = "101"
	add_room(map, "102", Vector3i(-16, 2, 1), "FOREST")
	overlay.set_room_entry("102", {"region": "fangorn"})
	add_room(map, "103", Vector3i(-15, 2, 0), "ROAD")
	rooms[Vector2i(-15, 2)] = "103"
	bake_made_up(map, overlay)
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "6")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	var footprint := Vector3i(-2, 3, 0)
	map.layout.claimed.cells[MapLayout.WORLD] = {footprint: true}
	var filler: Node = window.map_filler
	check(filler != null and filler.get_parent() == window, "The window holds the filler")
	filler.detail = "normal"
	filler.threaded = false
	filler.set("_version", -1)
	filler.build_all(window)
	var band: ForestBand = filler.band
	var near_field: int = 0
	for cell: Vector2i in band.cells:
		var entry: Array = band.cells[cell]
		check(not rooms.has(cell) and cell != Vector2i(footprint.x, footprint.y), "No band cell on a room or footprint: %s" % cell)
		check(int(entry[0]) >= 1 and int(entry[0]) <= 5, "A band cell within the band: %s %s" % [cell, entry])
		check(str(entry[1]) == "fangorn", "A band cell is Fangorn's")
		if cell == Vector2i(8, 2) or cell == Vector2i(9, 3):
			near_field += 1
	check(near_field == 0, "The field room outvotes the wood beside it")
	check(band.cells.has(Vector2i(6, 2)) and band.cells.has(Vector2i(-3, -3)) and not band.cells.has(Vector2i(-6, 2)),
		"The band reaches 5 cells and no further")
	print("Band: %d cells; census within 3: %s" % [band.cells.size(), band.census(3)])
	var halves := ForestBand.new()
	halves.specs = band.specs
	halves.seeds = band.seeds
	halves.voters = band.voters
	halves.hills = band.hills
	halves.open = band.open
	var all: Array = band.seeds.keys()
	all.sort()
	halves.light(all.slice(all.size() / 2))
	halves.light(all.slice(0, all.size() / 2))
	check(halves.cells == band.cells, "Lit in two halves the band is the band lit at once")
	var spec: Dictionary = band.specs["fangorn"]
	var tier: Dictionary = MapFillerScript.DETAIL["normal"]
	var road: Callable = func(p: Vector2) -> Color:
		return Color(0, 0, 0.8, 0) if p.x > 6.75 and p.x < 7.0 else (Color(0, 0, 0, 0.9) if p.y > -1.2 and p.y < -0.9 else Color(1, 0, 0, 0))
	var open: Callable = func(p: Vector2) -> bool:
		var kind: Color = road.call(p)
		return ForestBand.open_class(kind)
	var flat: Callable = func(_p: Vector2) -> float: return 10.0
	var on_road: int = 0
	var pieces_seen: int = 0
	for cell: Vector2i in band.cells:
		var first: Array = ForestBand.cell_pieces(cell, band.cells[cell], spec, tier, flat, open)
		check(first == ForestBand.cell_pieces(cell, band.cells[cell], spec, tier, flat, open), "The pieces of %s are the same twice" % cell)
		for piece: Array in first:
			pieces_seen += 1
			var at: Vector3 = piece[1]
			if (at.x > 6.75 and at.x < 7.0) or (at.z > -1.2 and at.z < -0.9):
				on_road += 1
			check(absf(at.x - cell.x) <= 0.5 and absf(at.z - cell.y) <= 0.5 and is_equal_approx(at.y, 10.0 - ForestBand.SINK),
				"A piece stands in its cell on the land, sunk: %s in %s" % [at, cell])
	check(pieces_seen > 300 and on_road == 0, "Pieces, none on water or road texels: %d, %d on them" % [pieces_seen, on_road])
	var lifted: int = 0
	var treetop: int = 0
	for chunk: Variant in filler.get("_by_chunk"):
		for piece: Array in filler.pieces_of(chunk, MapFillerScript.DETAIL["normal"]):
			var cell: Vector2i = piece[2]
			treetop += 1 if cell.x <= -11 else 0
			var y: float = (piece[1] as Transform3D).origin.y
			if not is_equal_approx(y, -ForestBand.SINK):
				lifted += 1
	check(treetop > 0, "The tree-top room's band is drawn (%d pieces)" % treetop)
	check_eq(lifted, 0, "No filler tree stands off the land, whatever its seed's storey")
	var normal: int = filler.piece_count()
	check(normal > 300, "The window draws the band: %d pieces in %d chunks" % [normal, filler.chunks.size()])
	var stray: int = 0
	for drawn: Array in filler.drawn_pieces():
		if (drawn[3] as Color).a < 0.0:
			continue
		var at: Vector3 = (drawn[1] as Transform3D).origin
		var cell := Vector2i(roundi(at.x / Grid.SIZE + window.origin.x), roundi(-at.z / Grid.SIZE + window.origin.y))
		if rooms.has(cell) or cell == Vector2i(footprint.x, footprint.y):
			stray += 1
	check(stray == 0, "No piece on a room or the footprint: %d" % stray)
	not_pickable(filler)
	await worker_as_at_once(window, filler)
	var wide: int = 0
	for chunk: Vector2i in filler.chunks:
		for child: Node in filler.chunks[chunk].get_children():
			var layer := child as MultiMeshInstance3D
			if layer == null or layer.multimesh.instance_count == 0:
				continue
			var low := Vector2(INF, INF)
			var high := Vector2(-INF, -INF)
			var poses: Array = BatchPoses.of(layer)
			for pose: Transform3D in poses:
				low = low.min(Vector2(pose.origin.x, pose.origin.z))
				high = high.max(Vector2(pose.origin.x, pose.origin.z))
			check(poses.size() == layer.multimesh.instance_count, "A filler layer keeps its poses")
			if high.x - low.x > FillerPose.LAYER_CELL or high.y - low.y > FillerPose.LAYER_CELL:
				wide += 1
	check(wide == 0, "No filler layer wider than a cell of %.0f units: %d" % [FillerPose.LAYER_CELL, wide])
	filler.tree_shadows = "off"
	for word: String in ["near", "normal", "far"]:
		filler.detail = word
		filler.build_all(window)
		var cap: int = int(MapFillerScript.DETAIL[word]["cap"])
		for key: String in filler.totals():
			check(filler.totals()[key] <= cap, "%s: %s is capped at %d: %d" % [word, key, cap, filler.totals()[key]])
		print("Tier %s: %d pieces, %s; shadow layers %d" % [word, filler.piece_count(), filler.totals(), filler.shadow_layers.size()])
		if word == "near":
			check(filler.piece_count() < normal, "Near draws fewer: %d < %d" % [filler.piece_count(), normal])
		var casting: int = 0
		for layer: MultiMeshInstance3D in filler.shadow_layers.values():
			if layer.visible and layer.multimesh.instance_count > 0:
				casting += 1
		check(casting == 0, "%s with tree shadows off: no shadow layer (%d)" % [word, casting])
		for chunk: Vector2i in filler.chunks:
			for child: Node in filler.chunks[chunk].get_children():
				check((child as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "A chunk casts no shadow")
				check(child.is_in_group(DrawReach.GROUP)
					and is_equal_approx(float(child.get_meta(DrawReach.META_REACH, 0.0)), DrawReach.far_reach(word) + MapFillerScript.LAYER_EXTENT),
					"%s: no band layer without its reach from the body" % word)
			check(filler.middle_of(chunk).distance_to(filler.player_cell(window)) <= filler.reach_now() / Grid.SIZE + MapFillerScript.CHUNK * 0.75,
				"%s: no chunk built past the band's reach" % word)
	for shadows: String in ["near", "all"]:
		filler.tree_shadows = shadows
		filler.detail = "normal"
		filler.build_all(window)
		var layers: int = 0
		for layer: MultiMeshInstance3D in filler.shadow_layers.values():
			if layer.visible and layer.multimesh.instance_count > 0:
				layers += 1
		var cast: bool = true
		for chunk: Vector2i in filler.chunks:
			for child: Node in filler.chunks[chunk].get_children():
				cast = cast and (child as GeometryInstance3D).cast_shadow == (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows == "all"
					else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		check(cast and (layers > 0) == (shadows == "near"), "tree shadows %s: chunks %s, %d shadow layers" % [shadows,
			"casting" if shadows == "all" else "not casting", layers])
	filler.tree_shadows = "off"
	filler.build_all(window)
	var key: String = filler.totals().keys()[0]
	var wanted: Dictionary = MapFillerScript.DETAIL["normal"].duplicate()
	wanted["cap"] = 50
	filler.detail = "normal"
	filler.build_all(window)
	filler.clear_chunks()
	for chunk: Vector2i in filler.get("_by_chunk").keys():
		filler.take_chunk(chunk, filler.pose_now(chunk, wanted), wanted)
	check(int(filler.totals().get(key, 0)) <= 50 and not filler.capped.is_empty(), "A cap of 50 holds: %d" % int(filler.totals().get(key, 0)))
	filler.clear_chunks()
	filler.build_all(window)
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	DiscoveryPolicy.of(map).configure(map, knowledge.data, true)
	filler.build_all(window)
	check(filler.piece_count() == 0 and filler.band.cells.is_empty(), "Discovery: nothing drawn with nothing entered: %d" % filler.piece_count())
	knowledge.record_visit(map, "36", "live")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, true)
	await frames(2)
	filler.build_all(window)
	var seed := Vector2i(5, 5)
	var round_seed: bool = not filler.band.cells.is_empty()
	for cell: Vector2i in filler.band.cells:
		if maxi(absi(cell.x - seed.x), absi(cell.y - seed.y)) > 5:
			round_seed = false
	check(round_seed and filler.piece_count() > 0 and not filler.band.cells.has(Vector2i(-2, -2)),
		"Discovery: the band only round the room entered: %d cells, %d pieces" % [filler.band.cells.size(), filler.piece_count()])
	DiscoveryPolicy.of(map).configure(map, knowledge.data, false)
	filler.build_all(window)
	check(filler.piece_count() >= normal * 0.9, "The mode off draws it all again: %d" % filler.piece_count())
	race_with_editor(filler, map, overlay)
	window.details_shown = false
	await frames(2)
	check(not filler.visible, "Hidden in the whole-map view")
	knowledge.free()
	window.queue_free()
	await frames(2)

func race_with_editor(filler: Node, map: MapCatalogue, overlay: MapOverlay) -> void:
	var regions: Dictionary = overlay.regions()
	var block: Variant = (regions["fangorn"] as Dictionary)["filler"]
	var stale: int = 0
	filler.threaded = true
	for round: int in range(40):
		filler.call("prepare", DiscoveryPolicy.of(map))
		(regions["fangorn"] as Dictionary).erase("filler")
		WorkerThreadPool.wait_for_task_completion(int(filler.get("_task")))
		filler.set("_task", -1)
		var made: ForestBand = filler.get("_made")
		if made == null or not made.specs.has("fangorn") or made.seeds.is_empty():
			stale += 1
		(regions["fangorn"] as Dictionary)["filler"] = block
	filler.threaded = false
	check(stale == 0, "The band built meanwhile holds the pre-edit region: %d of 40 rounds saw the edit" % stale)

func not_pickable(filler: Node) -> void:
	var bodies: int = 0
	var undecorated: int = 0
	var nodes: Array[Node] = [filler]
	while not nodes.is_empty():
		var node: Node = nodes.pop_back()
		nodes.append_array(node.get_children())
		if node is CollisionObject3D or node is CollisionShape3D:
			bodies += 1
		if node is MultiMeshInstance3D and not node.get_meta("decorative", false):
			undecorated += 1
	check(bodies == 0 and undecorated == 0, "Not pickable: %d bodies, %d layers not decorative" % [bodies, undecorated])

func real_map(map_path: String) -> void:
	var world: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not world.error.is_empty():
		return
	var catalogue: MapCatalogue = world.catalogue
	var overlay: MapOverlay = world.overlay
	var snap_at: int = Time.get_ticks_usec()
	var snap: MapOverlay = OverlayCopies.reading_copy(overlay)
	print("Overlay reading copy (real map, main thread): %.2f ms" % ((Time.get_ticks_usec() - snap_at) / 1000.0))
	check(snap != null and snap.regions().size() == overlay.regions().size(), "The reading copy carries the regions")
	var started: int = Time.get_ticks_msec()
	var band: ForestBand = ForestBand.for_map(catalogue, overlay)
	band.light_all()
	print("Band: %d seeds, %d voters, %d cells in %d ms" % [band.seeds.size(), band.voters.size(), band.cells.size(),
		Time.get_ticks_msec() - started])
	var within: Dictionary = band.census(3, GROUPS)
	var all: Dictionary = band.census(5, GROUPS)
	for name: String in WOODS:
		var count: int = int(within.get(name, 0))
		print("Census %s: %d within 3 (the design note's %d), %d within 5" % [name, count, DESIGN[name], int(all.get(name, 0))])
		check(count > 0 and int(all.get(name, 0)) >= count, "%s has a band, wider within 5 than within 3: %d, %d" % [name, count,
				int(all.get(name, 0))])
	rule_checks(band)
	var edge: String = "106088"
	if catalogue.room_table.has(edge):
		var at: Vector3i = catalogue.layout.cell_of(edge)
		var beside: int = 0
		var pieces: int = 0
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var cell := Vector2i(at.x + dx, at.y + dy)
				if not band.cells.has(cell):
					continue
				beside += 1
				check(catalogue.layout.rooms_at(MapLayout.WORLD, Vector3i(cell.x, cell.y, at.z)).is_empty(), "A band cell has no room: %s" % cell)
				pieces += ForestBand.cell_pieces(cell, band.cells[cell], band.specs[band.cells[cell][1]], MapFillerScript.DETAIL["normal"],
					Callable(), Callable()).size()
		check(beside > 0 and pieces >= 12, "At the dark wood's edge (%s) its trees go on past the last room: %d cells, %d trees" % [edge, beside, pieces])
	dry_feet(catalogue, band)
	look_at(catalogue, band)

func dry_feet(catalogue: MapCatalogue, band: ForestBand) -> void:
	var settled: SettledLand = SettledLand.of(catalogue.layout)
	check(settled != null and settled.surface.loaded, "The map's land is loaded")
	if settled == null or not settled.surface.loaded:
		return
	var ground: GroundHeight = catalogue.layout.ground.frozen()
	var box: Array = [settled.surface.west, settled.surface.north, settled.surface.width]
	var open: Callable = func(p: Vector2) -> bool: return FillerPose.stands_open(ground, settled.surface.classes, box, p)
	var land: Callable = func(p: Vector2) -> float: return ground.at(p.x * Grid.SIZE, -p.y * Grid.SIZE)
	var wet: Array[String] = []
	var near_water: int = 0
	var trees: int = 0
	for cell: Vector2i in band.cells:
		if is_nan(ground.water_near(cell.x * Grid.SIZE, -cell.y * Grid.SIZE, Grid.SIZE)):
			continue
		near_water += 1
		for piece: Array in ForestBand.cell_pieces(cell, band.cells[cell], band.specs[band.cells[cell][1]], MapFillerScript.DETAIL["normal"], land, open):
			trees += 1
			var at: Vector3 = piece[1]
			if not is_nan(ground.water_over(at.x * Grid.SIZE, -at.z * Grid.SIZE)):
				wet.append("%s in %s" % [at, cell])
	check(near_water > 0 and trees > 0 and wet.is_empty(),
		"No filler tree of %d in %d cells by water stands in it: %d do, for example %s" % [trees, near_water, wet.size(), wet.slice(0, 6)])

func rule_checks(band: ForestBand) -> void:
	var wrong: Array[String] = []
	for cell: Vector2i in band.cells:
		var entry: Array = band.cells[cell]
		var d: int = int(entry[0])
		var seed: Vector2i = entry[3]
		var region: String = str(entry[1])
		var problem: String = ""
		if not band.seeds.has(seed) or str(band.seeds[seed][0]) != region:
			problem = "its seed %s is not a seed of %s" % [seed, region]
		elif maxi(absi(cell.x - seed.x), absi(cell.y - seed.y)) != d or d < 1 or d > band.reach_of(region):
			problem = "distance %d to %s is not within the band %d" % [d, seed, band.reach_of(region)]
		elif band.seeds.has(cell) or band.voters.has(cell):
			problem = "it is a seed or a voter"
		elif not band.open_for(cell, int(entry[2])):
			problem = "it is not open (a room, a footprint, water, road or the sea)"
		elif float(entry[4]) < 0.0 or float(entry[4]) > 1.0:
			problem = "its factor %s is outside 0 to 1" % entry[4]
		else:
			problem = nearer_than(band, cell, d)
		if not problem.is_empty() and wrong.size() < 8:
			wrong.append("%s: %s" % [cell, problem])
		elif not problem.is_empty():
			wrong.append("")
	check(wrong.is_empty(), "Every band cell follows the rule; %d do not, for example %s" % [wrong.size(), wrong.slice(0, 8)])
	var missing: Array[String] = []
	for seed: Vector2i in band.seeds:
		var region: String = str(band.seeds[seed][0])
		for dy: int in range(-2, 3):
			for dx: int in range(-2, 3):
				var d: int = maxi(absi(dx), absi(dy))
				var cell: Vector2i = seed + Vector2i(dx, dy)
				if d == 0 or d > band.reach_of(region) or band.cells.has(cell) or band.seeds.has(cell) or band.voters.has(cell):
					continue
				if d == 2 and (not nearer_than(band, cell, 2).is_empty() or voter_ring(band, cell, 1)):
					continue
				var z: int = int((band.nearest[cell] as Array)[2]) if band.nearest.has(cell) else int(band.seeds[seed][1])
				if band.open_for(cell, z):
					missing.append("%s (%d from %s)" % [cell, d, seed])
	check(missing.is_empty(), "Every open cell one or two from a lit seed with no voter nearer is in the band; %d are not, for example %s"
			% [missing.size(), missing.slice(0, 8)])

func voter_ring(band: ForestBand, cell: Vector2i, r: int) -> bool:
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			if maxi(absi(dx), absi(dy)) == r and band.voters.has(cell + Vector2i(dx, dy)):
				return true
	return false

func nearer_than(band: ForestBand, cell: Vector2i, d: int) -> String:
	for r: int in range(1, d):
		if voter_ring(band, cell, r):
			return "a voter stands nearer (%d) than its seed (%d)" % [r, d]
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				var other: Vector2i = cell + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and band.seeds.has(other) and r <= band.reach_of(str(band.seeds[other][0])):
					return "another seed stands nearer (%d) than its seed (%d)" % [r, d]
	return ""

func look_at(catalogue: MapCatalogue, band: ForestBand) -> void:
	var found: Dictionary = {}
	var cells: Array = band.seeds.keys()
	cells.sort()
	for seed: Vector2i in cells:
		var region: String = str(GROUPS.get(band.seeds[seed][0], band.seeds[seed][0]))
		var open_near: bool = false
		var banded: int = 0
		var hilly: bool = false
		for dy: int in range(-3, 4):
			for dx: int in range(-3, 4):
				var cell: Vector2i = seed + Vector2i(dx, dy)
				open_near = open_near or band.voters.has(cell)
				if band.cells.has(cell) and int(band.cells[cell][0]) == 1:
					banded += 1
					hilly = hilly or (float(band.cells[cell][4]) > 0.0 and float(band.cells[cell][4]) < 1.0)
		var id: String = str(band.seeds[seed][2][0])
		if catalogue.layout.frame_of(id) != MapLayout.WORLD:
			continue
		if open_near and banded >= 3 and not found.has(region):
			found[region] = id
		if hilly and banded >= 3 and not found.has("hills"):
			found["hills"] = id
	if not found.has("old_forest"):
		var ids: Array = catalogue.room_table.ids()
		ids.sort()
		for id: Variant in ids:
			if catalogue.layout.frame_of(str(id)) != MapLayout.WORLD:
				continue
			var at: Vector3i = catalogue.layout.cell_of(str(id))
			var cell := Vector2i(at.x, at.y)
			var beside: bool = false
			for dy: int in range(-2, 3):
				for dx: int in range(-2, 3):
					var entry: Array = band.cells.get(cell + Vector2i(dx, dy), [])
					beside = beside or (not entry.is_empty() and str(entry[1]) == "old_forest")
			if beside:
				found["old_forest"] = str(id)
				break
	for what: String in found:
		print("Look at %s: %s %s" % [what, found[what], catalogue.room_table.name_of(found[what])])
