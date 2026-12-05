# tier: map
extends "res://tests/test_support.gd"

# Ways up and down in open country stand on the ground as it is drawn (FIX.231; the user, 2026-10-16, at Shady Place
# 8475, its hidden way down to the Hidden Cave 9214 drawn as a hatch on a box standing well out of the snow: "this
# exit down is standing out, literally. and quite a lot").
#
#   ./run.sh --headless --script tests/ways_on_ground_smoke.gd -- --map=$(tools/store_paths.py map) [--block=430,470,-75,-40]
#
# On the real map, the shipped layers:
#   - map-wide, every way up or down placed in a room of open country (not indoors, not a miniature's or a space's
#     room; not open water, a slope, a ledge or a way on a side, which are laid on the ground by their own rules; not
#     the upper end of a facing pair, an arrow only): the drawn ground (GroundHeight.room_drawn_at() over the room's
#     relief and land edge, as GroundHeight.in_room() reads it on a floor without a kept grid) sampled on a 5 by 5
#     grid over the way's footprint (a way down: the opening it cuts, WayShape.hole(); a way up: WayShape.footprint()),
#     against the floor the way is built on (RoomWaysBuilder.way_floor()). PROUD: the floor more than PROUD over the
#     lowest ground under it, so its lining or its frame stands out of the land. BURIED: the ground more than BURIED
#     over the floor, so the land covers it. Held at nothing for the openings in the floor that FIX.231 sets into the
#     ground (RoomWaysBuilder.sunk(): their lining reaches up to the ground at the opening's corners, so the ground
#     over their floor is lined, not buried); printed, not held, for the rest (climbs, trees, slopes, ways up: the
#     follow-up FIX.232, with the land rework FEAT.52);
#   - built, at Shady Place 8475: the Descent's meshes' top no higher than the drawn ground round the opening.

const MapSource = preload("res://tests/map_source.gd")

## How far a way's floor may stand over the lowest ground under its footprint, and the ground over its floor.
const PROUD: float = 0.3
const BURIED: float = 0.3
## The samples across a footprint, each way.
const SAMPLES: int = 5

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

## The block to list in full, from --block=x0,x1,y0,y1 (cells, as MapLayout.cell_of() gives them); the Misty block's
## by default.
func block() -> Rect2i:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--block="):
			var v: PackedStringArray = argument.trim_prefix("--block=").split(",")
			if v.size() == 4:
				return Rect2i(int(v[0]), int(v[2]), int(v[1]) - int(v[0]), int(v[3]) - int(v[2]))
	return Rect2i(430, -75, 40, 35)

## The way's footprint on its floor, in its own frame (x across, z along), where the ground under it is read.
func footprint(direction: String, way: Dictionary) -> Rect2:
	return WayShape.hole(way) if direction == "down" else WayShape.footprint(way)

## The lowest and highest drawn ground over `rect` of the way's frame, in the room's frame.
func ground_span(relief: PackedFloat32Array, edge: PackedFloat32Array, direction: String, way: Dictionary, rect: Rect2) -> Vector2:
	var low: float = INF
	var high: float = -INF
	for i: int in range(SAMPLES):
		for j: int in range(SAMPLES):
			var local := Vector3(rect.position.x + rect.size.x * i / (SAMPLES - 1.0), 0.0,
				rect.position.y + rect.size.y * j / (SAMPLES - 1.0))
			var at: Vector3 = WayShape.in_room(direction, way, local)
			var y: float = GroundHeight.room_drawn_at(relief, edge, Vector2(at.x, at.z))
			low = minf(low, y)
			high = maxf(high, y)
	return Vector2(low, high)

## Whether the way is one that this check holds (the header).
func held(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, way: Dictionary) -> bool:
	if way.is_empty() or WayShape.arrow_only(way) or way.has("border"):
		return false
	if str(way.get("way", "")) == "water":
		return false
	if layout.realised(id) or MapPresentation.is_indoor(catalogue, overlay, id, layout):
		return false
	return true

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	var area: Rect2i = block()

	var ways: int = 0
	var proud: Array = []
	var buried: Array = []
	var cache: Dictionary = {}
	for id: String in catalogue.rooms:
		var placed: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [], cache)
		for direction: String in ["up", "down"]:
			var way: Dictionary = placed.get(direction, {})
			if not held(catalogue, overlay, layout, id, way):
				continue
			ways += 1
			var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, id)
			var edge: PackedFloat32Array = TerrainFacts.land_edge(catalogue, id)
			var span: Vector2 = ground_span(relief, edge, direction, way, footprint(direction, way))
			var ground: Callable = func(at: Vector2) -> float: return GroundHeight.room_drawn_at(relief, edge, at)
			var floor_y: float = RoomWaysBuilder.way_floor(direction, way, ground)
			var cell: Vector3i = layout.cell_of(id)
			var row: Dictionary = {"id": id, "direction": direction, "kind": str(way.get("way", "")), "door": bool(way.get("way_door", false)),
				"floor": snappedf(floor_y, 0.01), "low": snappedf(span.x, 0.01), "high": snappedf(span.y, 0.01),
				"cell": [cell.x, cell.y, cell.z], "placed_by": str(way.get("placed_by", "")),
				"name": str(catalogue.rooms[id].get("name", "")), "block": area.has_point(Vector2i(cell.x, cell.y)),
				"sunk": RoomWaysBuilder.sunk(direction, way)}
			if floor_y - span.x > PROUD:
				row["by"] = snappedf(floor_y - span.x, 0.01)
				proud.append(row)
			elif span.y - floor_y > BURIED and not row["sunk"]:
				row["by"] = snappedf(span.y - floor_y, 0.01)
				buried.append(row)
	var by_size := func(a: Dictionary, b: Dictionary) -> bool: return float(a["by"]) > float(b["by"])
	proud.sort_custom(by_size)
	buried.sort_custom(by_size)
	print("Map-wide: %d ways up or down in open country" % ways)
	for list: Array in [proud, buried]:
		var name: String = "proud" if list == proud else "buried"
		var kinds: Dictionary = {}
		for row: Dictionary in list:
			kinds[row["kind"]] = int(kinds.get(row["kind"], 0)) + 1
		print("  %s (more than %.1f): %d, by kind %s" % [name, PROUD if list == proud else BURIED, list.size(), kinds])
		for row: Dictionary in list.slice(0, 15):
			print("    %s %s %s %s: %.2f (floor %.2f, ground %.2f..%.2f, cell %s, %s)" % [row["id"], row["name"], row["direction"],
				row["kind"], row["by"], row["floor"], row["low"], row["high"], row["cell"], row["placed_by"]])
		print("  in the block %s:" % area)
		for row: Dictionary in list:
			if row["block"]:
				print("    %s %s %s %s%s: %.2f (floor %.2f, ground %.2f..%.2f, cell %s, %s)" % [row["id"], row["name"], row["direction"],
					row["kind"], " (door)" if row["door"] else "", row["by"], row["floor"], row["low"], row["high"], row["cell"], row["placed_by"]])
	var report: String = OS.get_environment("WAYS_GROUND_REPORT")
	if not report.is_empty():
		var file := FileAccess.open(report, FileAccess.WRITE)
		file.store_string(JSON.stringify({"ways": ways, "proud": proud, "buried": buried}, "\t"))
	var sunk_proud: Array = proud.filter(func(row: Dictionary) -> bool: return row["sunk"])
	print("  of them openings set into the ground (held): proud %d; the rest (FIX.232, printed): proud %d, buried %d"
		% [sunk_proud.size(), proud.size() - sunk_proud.size(), buried.size()])
	check(sunk_proud.is_empty(), "No opening in the floor in open country stands more than %.1f over the ground under it: %s"
		% [PROUD, sunk_proud.map(func(row: Dictionary) -> String: return "%s %s %.2f" % [row["id"], row["name"], row["by"]])])

	# Built, at Shady Place.
	app.navigator.confirm_room("8475", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for i: int in range(6):
		await process_frame
	var view: MapRoomView = app.window.views.get("8475")
	var descent: Node3D = view.find_child("Descent", true, false) if view != null else null
	check(descent != null, "Shady Place's way down is drawn")
	if descent != null:
		var way: Dictionary = view.anchors["exit:down"]
		var top: float = -INF
		for node: Node in descent.find_children("*", "MeshInstance3D", true, false):
			var instance := node as MeshInstance3D
			if instance.mesh == null or not instance.is_visible_in_tree():
				continue
			var box: AABB = instance.global_transform * instance.mesh.get_aabb()
			top = maxf(top, box.end.y)
		var low: float = INF
		var high: float = -INF
		var rect: Rect2 = WayShape.hole(way)
		for i: int in range(SAMPLES):
			for j: int in range(SAMPLES):
				var local := Vector3(rect.position.x + rect.size.x * i / (SAMPLES - 1.0), 0.0, rect.position.y + rect.size.y * j / (SAMPLES - 1.0))
				var at: Vector3 = RoomGroundFrame.from_ground(view, WayShape.in_room("down", way, local))
				var ground: float = GroundHeight.in_room(view, at)
				var y: float = (view.global_transform * Vector3(at.x, ground, at.z)).y
				low = minf(low, y)
				high = maxf(high, y)
		print("  Shady Place 8475's way down (%s): its pieces' top %.2f, the ground round its opening %.2f..%.2f" % [way.get("way"), top, low, high])
		check(top - high < PROUD, "Shady Place's way down stands no more than %.1f over the highest ground round its opening: %.2f"
			% [PROUD, top - high])
	print("Ways on ground smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
