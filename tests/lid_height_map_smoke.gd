# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const MapSource = preload("res://tests/map_source.gd")

const TOLERANCE: float = 0.1
const COLUMN: float = 0.5
const REACHED: float = 0.75
const STANDING: float = 0.9
const WALL_LAYERS: Array[String] = ["wall", "walls"]
const ROOF_LAYERS: Array[String] = ["roof"]

func run() -> void:
	_a_roof_floating_over_its_own_walls_is_told()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path)
	check(laid.error.is_empty(), "the map is laid out: " + laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	var layout: MapLayout = laid.catalogue.layout
	var index := MapBuildings.new()
	index.configure(laid.catalogue, laid.overlay)
	var eaves: float = MapRoof.eave_height()
	var seen: Dictionary = {}
	var lids: int = 0
	var low: int = 0
	var floating: Array[String] = []
	var by_model: int = 0
	var own_gaps: Dictionary[String, float] = {}
	for id: String in laid.catalogue.room_table.ids():
		var key: String = index.key_of(id)
		if key.is_empty() or seen.has(key):
			continue
		seen[key] = true
		var building: Dictionary = index.building(key)
		var levels: Dictionary = {}
		for cell: Variant in building["cells"]:
			levels[(cell as Vector3i).z] = true
		for level: int in levels:
			var cluster: Dictionary = BuildingIndex.on_level(building, level, level, layout)
			if cluster.is_empty():
				continue
			lids += 1
			var drawn: Dictionary = BuildingIndex.cluster_of(laid.catalogue, str(cluster["anchor"]))
			var model: String = MapRoof.named_model_of(drawn)
			if HouseKitCrown.is_plan(model):
				cluster = cluster.merged({"roof": drawn["roof"]}, true)
			var placed: Transform3D = LidPlacement.of_house(laid.catalogue, cluster, layout.frame_of(str(cluster["anchor"])), Vector3i.ZERO)
			var lid_scale: float = placed.basis.get_scale().y
			if HouseKitCrown.is_plan(model) and not own_gaps.has(model):
				own_gaps[model] = _roof_gap(TypedRead.dict_of(JsonFile.fixed(model)))
			var has_own: bool = own_gaps.has(model)
			if has_own:
				by_model += 1
				var scale: float = _most_fit(layout, cluster, TypedRead.dict_of(JsonFile.fixed(model))) * maxf(lid_scale, 1.0)
				if is_nan(own_gaps[model]):
					if _has_roof(TypedRead.dict_of(JsonFile.fixed(model))):
						floating.append("%s %s: %s roof stands over none of its own walls" % [key,
							laid.catalogue.room_table.name_of(key), model.get_file()])
				elif _floats(own_gaps[model], scale):
					floating.append("%s %s: %s roof stands %.2f over its own walls" % [key,
						laid.catalogue.room_table.name_of(key), model.get_file(), own_gaps[model] * scale])
			for room: Variant in cluster["rooms"]:
				var own: float = minf(layout.scale_of(str(room)), 1.0)
				var gap: float = lid_scale * eaves - own * (eaves - MapRoof.CLEARANCE)
				if own < 1.0 - 0.001:
					low += 1
				if not has_own and gap > MapRoof.CLEARANCE + TOLERANCE:
					floating.append("%s %s: room %s %s drawn at %.2f under a lid at %.2f, %.2f over its walls" % [key,
						laid.catalogue.room_table.name_of(key), room, laid.catalogue.room_table.name_of(str(room)), own, lid_scale, gap])
					break
	print("lids: %d; rooms drawn lower than full size under them: %d; floating over a room's walls: %d" % [lids, low, floating.size()])
	print("lids measured by their model's own walls and roof: %d" % by_model)
	for model: String in own_gaps:
		print("  %s: roof %.2f over its walls" % [model.get_file(), own_gaps[model]])
	for line: String in floating:
		print("  " + line)
	check(lids > 500, "the map's lids are measured: %d" % lids)
	check(by_model > 0, "named house models are measured by their own walls and roof: %d" % by_model)
	check(floating.is_empty(), "no lid floats over its own building's walls (%d do): %s" % [floating.size(), floating.slice(0, 8)])
	end_test(0)

func _has_roof(plan: Dictionary) -> bool:
	return TypedRead.arr(plan, "placements").any(func(row: Variant) -> bool:
		return TypedRead.text(TypedRead.dict_of(row), "layer") in ROOF_LAYERS)

func _floats(gap: float, scale: float) -> bool:
	return gap * scale > MapRoof.CLEARANCE + TOLERANCE

func _most_fit(layout: MapLayout, cluster: Dictionary, plan: Dictionary) -> float:
	var record: Dictionary = TypedRead.dict(TypedRead.dict(cluster, "roof"), "house")
	var drawn := Rect2()
	for room: Variant in cluster["rooms"]:
		if not MapRoof.stood_on(record, str(room)):
			continue
		var rect: Rect2 = layout.rect_of(str(room))
		drawn = rect if drawn.size == Vector2.ZERO else drawn.merge(rect)
	var across: float = drawn.size.x * Grid.SIZE
	var deep: float = drawn.size.y * Grid.SIZE
	var size: Vector3 = HouseKitCrown.plan_box(plan).size
	return maxf(SmialModel.named_fit(across, deep, size), SmialModel.named_fit(deep, across, size))

func _roof_gap(plan: Dictionary) -> float:
	var walls: Dictionary[Vector2i, float] = _columns(plan, WALL_LAYERS, true)
	var roof: Dictionary[Vector2i, float] = _columns(plan, ROOF_LAYERS, false)
	var gaps: Array[float] = []
	var top: float = 0.0
	for at: Vector2i in walls:
		top = maxf(top, walls[at])
	for at: Vector2i in walls:
		if roof.has(at) and walls[at] >= top * STANDING:
			gaps.append(roof[at] - walls[at])
	if gaps.is_empty():
		return NAN
	gaps.sort()
	return gaps[int((gaps.size() - 1) * REACHED)]

func _columns(plan: Dictionary, layers: Array[String], highest: bool) -> Dictionary[Vector2i, float]:
	var part: Dictionary = plan.duplicate()
	part["placements"] = TypedRead.arr(plan, "placements").filter(func(row: Variant) -> bool:
		var piece: Dictionary = TypedRead.dict_of(row)
		return TypedRead.text(piece, "layer") in layers and TypedRead.text(piece, "only", "near") == "near" \
			and TypedRead.text(piece, "part") != "door_leaf" \
			and not TypedRead.text(piece, "key").get_file().begins_with("reveal-"))
	var body := HouseKitCrown.Pour.new()
	var ground := HouseKitCrown.Pour.new()
	HouseKitCrown.append_plan(part, Vector3.ZERO, body, ground, HouseKitCrown.Panes.new("lid", false))
	var columns: Dictionary[Vector2i, float] = {}
	for key: String in body.kinds:
		var faces: PackedVector3Array = body.mesh_of(key).get_faces()
		for first: int in range(0, faces.size(), 3):
			var a: Vector3 = faces[first]
			var b: Vector3 = faces[first + 1]
			var c: Vector3 = faces[first + 2]
			var longest: float = maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
			var steps: int = maxi(ceili(longest / (COLUMN * 0.5)), 1)
			for i: int in steps + 1:
				for j: int in steps + 1 - i:
					var point: Vector3 = a + (b - a) * (float(i) / steps) + (c - a) * (float(j) / steps)
					var at := Vector2i(floori(point.x / COLUMN), floori(point.z / COLUMN))
					var held: float = columns.get(at, point.y)
					columns[at] = maxf(held, point.y) if highest else minf(held, point.y)
	return columns

func _a_roof_floating_over_its_own_walls_is_told() -> void:
	var seated: float = _roof_gap(_made_house(0.0))
	var raised: float = _roof_gap(_made_house(1.0))
	check(not is_nan(seated) and not _floats(seated, 1.0), "a made-up house whose roof sits on its walls does not float: %.2f" % seated)
	check(not is_nan(raised) and _floats(raised, 1.0), "a made-up house whose roof hangs over its own walls is told: %.2f" % raised)

func _made_house(lift: float) -> Dictionary:
	var rows: Array = []
	for z: float in [-2.0, 2.0]:
		rows.append({"layer": "walls", "origin": [0.0, 1.0, z], "size": [6.0, 2.0, 0.4]})
	for x: float in [-2.8, 2.8]:
		rows.append({"layer": "wall", "origin": [x, 1.0, 0.0], "size": [0.4, 2.0, 3.6]})
	for z: float in [-2.35, 2.35]:
		rows.append({"layer": "wall", "origin": [0.0, 0.15, z], "size": [6.0, 0.3, 0.1]})
	rows.append({"layer": "roof", "origin": [0.0, 2.1 + lift, 0.0], "size": [6.4, 0.2, 4.8]})
	return {"placements": rows}
