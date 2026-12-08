extends SceneTree
# Why things float (2026-10-19): the ways over the ground as they are DRAWN, against the land under them. tools/way_contact.gd
# measures a way's planned points (GroundWays: world units) against GroundHeight.at(); this carries the same points through the
# transform the builder room's view draws them in (MapRoomView.build_vertical_exit(): WayShape.local_points() subtracts the
# room's rectangle middle and stand height, then the points stand in the view's Ground, under RectIndex.room_transform() and
# MapRoomView.ground_basis()) and measures them where they land.
#
# Map-wide (from the layout, no room built): every ground way's ends and ladder stage ends, planned and drawn, and the land at
# the drawn point. The drawn transform is the view's: room_transform(builder) * ground_basis(relief). Also the land's ring 0 as its
# mesh draws it (ring0_mesh(): vertices a quarter lattice quad apart, flat between) against at(), at each end and at 16 points round
# it, by whether the lattice quad is crossed by a cut (mesh_gap_*, near_cut_*, near_uncut_*).
# --live: boots the game at each room of --rooms, then reads the actual GroundWay meshes of the views in the window, the
# views' transforms, the land as drawn (Walker.land_now(): the shader's CPU copy) and the room floors' meshes at the ends.
#
#   GODOT_SLOTS=1 tools/godot_slot.sh ./run.sh --headless --script tools/float_probe.gd -- --map=MAP.xml [--rooms=101929] [--live] [--out=FILE]

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const LandRingsScript = preload("res://src/runtime/world/land_rings.gd")
const TOLERANCE: float = 0.1

var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	var named: PackedStringArray = HeadlessWorld.argument("rooms", "101929", "1").split(",", false)
	if HeadlessWorld.argument("live", "", "1").is_empty():
		var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
		if loaded.has("error"):
			push_error(str(loaded["error"]))
			quit(1)
			return
		var report: Dictionary = census(loaded["catalogue"], loaded.get("overlay", null), named)
		print("float_probe: %s" % JSON.stringify(report["counts"]))
		var rows: Array = report["rows"]
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["drawn_off"]) > float(b["drawn_off"]))
		print("float_probe: worst drawn ends (builder, pair, piece, dims, storey, end, planned dy, drawn dy, moved):")
		for row: Dictionary in rows.slice(0, 30):
			print("  %s" % JSON.stringify(row))
		for row: Dictionary in rows:
			for id: String in named:
				if id in (row["pair"] as Array):
					print("  named %s" % JSON.stringify(row))
		var out: String = HeadlessWorld.argument("out", "", "1")
		if not out.is_empty():
			var file := FileAccess.open(out, FileAccess.WRITE)
			file.store_string(JSON.stringify({"tool": "tools/float_probe.gd", "counts": report["counts"], "rows": rows}, " ", false))
			file.close()
		quit(0)
		return
	await live(map_path, named)
	quit(0)

## The view's drawn transform of room `id`'s Ground, in world units (window origin 0): what a ground-frame point is drawn by.
static func ground_transform(layout: MapLayout, id: String) -> Transform3D:
	return RectIndex.room_transform(layout, id) * Transform3D(RoomGroundFrame.ground_basis(ReliefScale.of(layout, id)), Vector3.ZERO)

## Every ground way's drawn ends against the land: {"counts", "rows"} (a row per way end whose drawn point is off).
static func census(catalogue: MapCatalogue, overlay: MapOverlay, named: PackedStringArray) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var ground: GroundHeight = layout.ground
	var cache: Dictionary = {}
	var seen: Dictionary = {}
	var rows: Array = []
	var counts: Dictionary = {"ways": 0, "ends": 0, "planned_off": 0, "drawn_off": 0, "ways_drawn_off": 0, "builders_stretched": 0,
		"builders_storey": 0, "builders_floor_ne_stand": 0, "off_by_cause": {}}
	var gaps: Array = []
	seed(19)
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for key_id: Variant in ids:
		var room: String = str(key_id)
		var ways: Dictionary = RoomLayout.placed_ways(catalogue, overlay, room, [], cache)
		var todo: Array = []
		for direction: String in ["up", "down"]:
			var planned: Dictionary = (ways.get(direction, {}) as Dictionary).get("ground_way", {})
			if not planned.is_empty():
				todo.append([str(planned.get("builder", "")), [str(planned["lo"]), str(planned["hi"])], planned, "exit"])
		# The steep paths' climbs (PathClimbs.build(): built by the climb's room into its Ground, the same subtraction).
		for piece_of: Dictionary in PathClimbPieces.pieces(catalogue, overlay, room):
			var record: PathRecord = piece_of["record"] as PathRecord
			todo.append([room, [record.from, record.to] if record != null else [room, ""], piece_of["way"], "path", "%s|%d" % [room, int(piece_of["side"])]])
		for job: Array in todo:
			var planned: Dictionary = job[2]
			if not bool(planned.get("land", false)):
				continue
			var piece: String = str(planned.get("piece", ""))
			if piece in ["arrow", "model", "rope", ""]:
				continue
			var builder: String = job[0]
			if builder.is_empty() or not catalogue.rooms.has(builder):
				continue
			var pair: Array = job[1]
			pair.sort()
			var key: String = str(job[3]) + "|".join(PackedStringArray(pair)) + (str(job[4]) if job.size() > 4 else "")
			if seen.has(key):
				continue
			seen[key] = true
			counts["ways"] += 1
			counts["ways_" + str(job[3])] = int(counts.get("ways_" + str(job[3]), 0)) + 1
			var dims: Vector2 = layout.dims_of(builder) * ReliefScale.of(layout, builder)
			var storey: int = layout.storey_of(builder)
			var lift: float = ground.stand_height(builder) - ground.room_floor(builder)
			var stretched: bool = not dims.is_equal_approx(Vector2.ONE)
			counts["builders_stretched"] += 1 if stretched else 0
			counts["builders_storey"] += 1 if storey != 0 else 0
			counts["builders_floor_ne_stand"] += 1 if absf(lift) > 0.01 else 0
			var middle: Vector2 = layout.rect_of(builder).get_center()
			var base := Vector3(middle.x * Grid.SIZE, ground.stand_height(builder), -middle.y * Grid.SIZE)
			var drawn_by: Transform3D = ground_transform(layout, builder)
			var ends: Array = []
			var profile: PackedVector3Array = planned.get("profile", PackedVector3Array())
			if profile.size() >= 2:
				ends.append(["profile first", profile[0]])
				ends.append(["profile last", profile[profile.size() - 1]])
			var stages: Array = planned.get("stages", [])
			if not stages.is_empty():
				ends.append(["ladder foot", stages[0][0]])
				ends.append(["ladder top", stages[stages.size() - 1][1]])
			var way_off: bool = false
			for end: Array in ends:
				var p: Vector3 = end[1]
				var drawn: Vector3 = drawn_by * (p - base)
				var planned_dy: float = p.y - ground.at(p.x, p.z)
				var drawn_dy: float = drawn.y - ground.at(drawn.x, drawn.z)
				# The land's ring 0 as its mesh draws it (vertices a quarter quad apart, between them flat) against at(), at the planned end.
				var mesh_gap: float = ring0_mesh(ground, p.x, p.z) - ground.at(p.x, p.z)
				counts["mesh_gap_most"] = maxf(float(counts.get("mesh_gap_most", 0.0)), absf(mesh_gap))
				var cut: bool = quad_cut(ground, p.x, p.z)
				if absf(mesh_gap) > TOLERANCE:
					counts["mesh_gap_ends"] = int(counts.get("mesh_gap_ends", 0)) + 1
					counts["mesh_gap_ends_cut" if cut else "mesh_gap_ends_uncut"] = int(counts.get("mesh_gap_ends_cut" if cut else "mesh_gap_ends_uncut", 0)) + 1
					gaps.append(absf(mesh_gap))
				# Round the end: 16 points within 4 units, the mesh against at(), by whether their lattice quad is cut.
				for k: int in range(16):
					var sx: float = p.x + randf_range(-4.0, 4.0)
					var sz: float = p.z + randf_range(-4.0, 4.0)
					var g: float = absf(ring0_mesh(ground, sx, sz) - ground.at(sx, sz))
					var bucket: String = "near_cut" if quad_cut(ground, sx, sz) else "near_uncut"
					counts[bucket + "_points"] = int(counts.get(bucket + "_points", 0)) + 1
					if g > TOLERANCE:
						counts[bucket + "_off"] = int(counts.get(bucket + "_off", 0)) + 1
					counts[bucket + "_most"] = maxf(float(counts.get(bucket + "_most", 0.0)), g)
				counts["ends"] += 1
				if absf(planned_dy) > TOLERANCE:
					counts["planned_off"] += 1
				var off: bool = absf(drawn_dy) > TOLERANCE
				var is_named: bool = false
				for id: String in named:
					is_named = is_named or id in pair
				if off:
					counts["drawn_off"] += 1
					way_off = true
					var cause: String = ("stretched %s" % [dims]) if stretched else ("storey %d" % storey) if storey != 0 else "other"
					if stretched:
						cause = "stretched"
					var by_cause: Dictionary = counts["off_by_cause"]
					by_cause[cause] = int(by_cause.get(cause, 0)) + 1
				if off or is_named:
					rows.append({"builder": builder, "pair": pair, "piece": piece, "kind": job[3], "dims": [snappedf(dims.x, 0.01), snappedf(dims.y, 0.01)],
						"storey": storey, "end": end[0], "planned": [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)],
						"drawn": [snappedf(drawn.x, 0.01), snappedf(drawn.y, 0.01), snappedf(drawn.z, 0.01)],
						"planned_dy": snappedf(planned_dy, 0.01), "mesh_gap": snappedf(mesh_gap, 0.01), "drawn_dy": snappedf(drawn_dy, 0.01), "drawn_off": snappedf(absf(drawn_dy), 0.01),
						"moved": snappedf(Vector2(drawn.x - p.x, drawn.z - p.z).length(), 0.01)})
			if way_off:
				counts["ways_drawn_off"] += 1
				counts["ways_drawn_off_" + str(job[3])] = int(counts.get("ways_drawn_off_" + str(job[3]), 0)) + 1
	gaps.sort()
	if not gaps.is_empty():
		counts["mesh_gap_median"] = snappedf(float(gaps[gaps.size() / 2]), 0.01)
		counts["mesh_gap_over_1"] = gaps.filter(func(g: float) -> bool: return g > 1.0).size()
	return {"counts": counts, "rows": rows}

## Whether the fine grid's lattice quad under (x, z) is crossed by a cut (cuts.bin bits of its north-west, north-east, south-west points).
static func quad_cut(ground: GroundHeight, x: float, z: float) -> bool:
	var east: float = x / Grid.SIZE
	var north: float = -z / Grid.SIZE
	var per: float = float(ground.land.per)
	var p := Vector2((east - (ground.land.west - 0.5)) * per - 0.5, ((ground.land.north + 0.5) - north) * per - 0.5).floor()
	var i: int = int(p.x)
	var j: int = int(p.y)
	return (ground.cut_bits(i, j) & 3) != 0 or (ground.cut_bits(i + 1, j) & 2) != 0 or (ground.cut_bits(i, j + 1) & 1) != 0

## The height ring 0's mesh draws at (x, z) in world units (WorldTerrain.ring0_arrays(): vertices at 1 + n * FINEST / RING0_SUB, each
## at the ground of its lattice quad, the small quad cut along its lattice quad's diagonal; the shader's ring0_height() is at() at a
## vertex), without the land's `base` and footprint drop: what the land's faces are between their vertices.
static func ring0_mesh(ground: GroundHeight, x: float, z: float) -> float:
	var step: float = LandRingsScript.FINEST / float(WorldTerrainScript.RING0_SUB)
	var q := Vector2((x - LandRingsScript.LATTICE) / step, (z - LandRingsScript.LATTICE) / step)
	var c: Vector2 = q.floor()
	var f: Vector2 = q - c
	var x0: float = LandRingsScript.LATTICE + c.x * step
	var z0: float = LandRingsScript.LATTICE + c.y * step
	# The lattice quad's parity, as GroundHeight reads it: the texel index of its north-west corner.
	var mid := Vector2(x0 + step * 0.5, z0 + step * 0.5)
	var east: float = mid.x / Grid.SIZE
	var north: float = -mid.y / Grid.SIZE
	var per: float = float(ground.land.per)
	var p := Vector2((east - (ground.land.west - 0.5)) * per - 0.5, ((ground.land.north + 0.5) - north) * per - 0.5).floor()
	var even: bool = ((int(p.x) + int(p.y)) & 1) == 0
	return GroundHeight.triangle_height(ground.at(x0, z0), ground.at(x0 + step, z0), ground.at(x0, z0 + step), ground.at(x0 + step, z0 + step), f, even)

## The game at each named room: the GroundWay meshes as built, against the land as drawn.
func live(map_path: String, named: PackedStringArray) -> void:
	create_timer(float(HeadlessWorld.argument("limit", "600", "1"))).timeout.connect(func() -> void:
		push_warning("float_probe: out of time")
		quit(2))
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("The map did not load")
		return
	var layout: MapLayout = app.catalogue.layout
	var ground: GroundHeight = layout.ground
	for id: String in named:
		app.navigator.request_room(id, true)
		await FiguresProbe.settle(self, app)
		var origin: Vector3i = app.window.origin
		var to_world := Vector3(origin.x * Grid.SIZE, 0.0, -origin.y * Grid.SIZE)
		var land: LandHeight = app.walker.land_now()
		print("live %s: window origin %s, land node y %.2f, land on %s" % [id, origin, app.world_terrain.global_position.y, land != null])
		for view_id: String in app.window.views:
			var view: MapRoomView = app.window.views[view_id]
			if view == null:
				continue
			var ways: Array[Node] = view.find_children("GroundWay", "Node3D", true, false)
			if ways.is_empty():
				continue
			var expected: Transform3D = RectIndex.room_transform(layout, view_id, MapLayout.WORLD, origin)
			print("  view %s: dims %s relief %.2f storey %d floor %.2f stand %.2f; view origin %s basis scale %s (room_transform %s); ground basis scale %s" % [
				view_id, layout.dims_of(view_id), ReliefScale.of(layout, view_id), layout.storey_of(view_id), ground.room_floor(view_id),
				ground.stand_height(view_id), view.global_transform.origin + to_world, view.global_transform.basis.get_scale(),
				expected.origin + to_world, RoomGroundFrame.ground_node(view).transform.basis.get_scale()])
			for node: Node in ways:
				var way := node as Node3D
				var low := Vector3.INF
				var high := -Vector3.INF
				for shown: Node in way.find_children("*", "MeshInstance3D", true, false):
					var mesh: Mesh = (shown as MeshInstance3D).mesh
					if mesh == null:
						continue
					var at: Transform3D = (shown as MeshInstance3D).global_transform
					for v: Vector3 in mesh.get_faces():
						var w: Vector3 = at * v + to_world
						if w.y < low.y:
							low = w
						if w.y > high.y:
							high = w
				if low == Vector3.INF:
					continue
				print("    GroundWay %s (%s): mesh lowest %s highest %s" % [way.get_path(), way.get_meta("piece", ""), low, high])
				for end: Array in [["lowest", low], ["highest", high]]:
					var p: Vector3 = end[1]
					var scene := p - to_world
					var drawn_land: float = land.drawn_at(Vector2(scene.x, scene.z)) if land != null else NAN
					var floor_top: Dictionary = FiguresProbe.drawn_ground(app, scene, {}, {}, 30.0)
					print("      %s: GroundHeight.at %.2f, land drawn (LandHeight.drawn_at) %.2f, room floor mesh %s; vertex dy over at() %.2f" % [
						end[0], ground.at(p.x, p.z), drawn_land, floor_top, p.y - ground.at(p.x, p.z)])
		# The planned ends of the named room's ways, and where the builder's transform draws them.
		var ways_planned: Dictionary = RoomLayout.placed_ways(app.catalogue, app.overlay, id, [], {})
		for direction: String in ["up", "down"]:
			var planned: Dictionary = (ways_planned.get(direction, {}) as Dictionary).get("ground_way", {})
			if planned.is_empty():
				continue
			var builder: String = str(planned.get("builder", ""))
			var stages: Array = planned.get("stages", [])
			print("  %s way %s-%s piece %s builder %s, %d stages" % [direction, planned.get("lo"), planned.get("hi"), planned.get("piece"), builder, stages.size()])
			var middle: Vector2 = layout.rect_of(builder).get_center()
			var base := Vector3(middle.x * Grid.SIZE, ground.stand_height(builder), -middle.y * Grid.SIZE)
			var view: MapRoomView = app.window.views.get(builder)
			for k: int in range(stages.size()):
				for e: int in range(2):
					var p: Vector3 = stages[k][e]
					var drawn: Vector3 = ground_transform(layout, builder) * (p - base)
					var live_drawn: Vector3 = (RoomGroundFrame.ground_node(view).global_transform * (p - base) + to_world) if view != null else Vector3.INF
					var scene := live_drawn - to_world
					print("    stage %d %s: planned %s at() %.2f | drawn %s at() %.2f | live drawn %s at() %.2f, land drawn %.2f" % [k, ["foot", "top"][e],
						p, ground.at(p.x, p.z), drawn, ground.at(drawn.x, drawn.z), live_drawn, ground.at(live_drawn.x, live_drawn.z),
						land.drawn_at(Vector2(scene.x, scene.z)) if land != null and view != null else NAN])
