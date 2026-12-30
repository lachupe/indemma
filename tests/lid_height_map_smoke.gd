# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const MapSource = preload("res://tests/map_source.gd")

const TOLERANCE: float = 0.1
const COLUMN: float = 0.5
const EAVE_REACH: int = 3
const LIFT: float = 1.0
const REACHED: float = 0.75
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
	var lifted_red: int = 0
	var lifted_green: Array[String] = []
	var roofless: Array[String] = []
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
			var anchor := str(cluster["anchor"])
			var drawn: Dictionary = BuildingIndex.cluster_of(laid.catalogue, anchor)
			var model: String = MapRoof.named_model_of(drawn)
			if HouseKitCrown.is_plan(model):
				cluster = cluster.merged({"roof": drawn["roof"]}, true)
			var placed: Transform3D = LidPlacement.of_house(laid.catalogue, cluster, layout.frame_of(anchor), Vector3i.ZERO)
			var lid_scale: float = placed.basis.get_scale().y
			var has_own: bool = HouseKitCrown.is_plan(model)
			if has_own:
				by_model += 1
				var plan: Dictionary = TypedRead.dict_of(JsonFile.fixed(model))
				if not own_gaps.has(model):
					own_gaps[model] = _roof_gap(plan)
					if not _has_roof(plan):
						roofless.append(model.get_file())
					else:
						var lifted: float = _roof_gap(_lifted(plan, LIFT))
						if not is_nan(lifted) and _floats(lifted, 1.0):
							lifted_red += 1
						else:
							lifted_green.append("%s %.2f" % [model.get_file(), lifted])
				var scale: float = _most_fit(layout, cluster, plan) * maxf(lid_scale, 1.0)
				if _has_roof(plan) and is_nan(own_gaps[model]):
					floating.append("%s %s: %s roof stands over none of its own walls" % [key,
						laid.catalogue.room_table.name_of(key), model.get_file()])
				elif _has_roof(plan) and _floats(own_gaps[model], scale):
					floating.append("%s %s: %s roof stands %.2f over its own walls" % [key,
						laid.catalogue.room_table.name_of(key), model.get_file(), own_gaps[model] * scale])
			for room: Variant in cluster["rooms"]:
				var body: String = str(room) if walled(str(room)) else anchor
				if walled(body) and (body == str(room) or stands_within(layout, body, str(room))):
					var short: float = wall_shortfall(body)
					if short > TOLERANCE:
						floating.append("%s %s: room %s: the tower body of %s stops %.2f short of its roof or floor" % [key,
							laid.catalogue.room_table.name_of(key), room, body, short])
						break
					continue
				var own: float = minf(layout.scale_of(str(room)), 1.0)
				var gap: float = lid_scale * eaves - own * (eaves - MapRoof.CLEARANCE)
				if own < 1.0 - 0.001:
					low += 1
				if not has_own and gap > MapRoof.CLEARANCE + TOLERANCE:
					floating.append("%s %s: room %s %s drawn at %.2f under a lid at %.2f, %.2f over its walls" % [key,
						laid.catalogue.room_table.name_of(key), room, laid.catalogue.room_table.name_of(str(room)), own, lid_scale, gap])
					break
	print("lids: %d; rooms drawn lower than full size under them: %d; floating over a room's walls: %d" % [lids, low, floating.size()])
	print("lids measured by their model's own walls and roof: %d; models: %d; roofless from their data: %d; roof lifted %.1f told: %d, not told: %d" % [by_model,
		own_gaps.size(), roofless.size(), LIFT, lifted_red, lifted_green.size()])
	for model: String in own_gaps:
		print("  %s: roof %.2f over its walls" % [model.get_file(), own_gaps[model]])
	for line: String in roofless:
		print("  roofless: " + line)
	for line: String in lifted_green:
		print("  lifted and not told: " + line)
	for line: String in floating:
		print("  " + line)
	check(lids > 500, "the map's lids are measured: %d" % lids)
	check(floating.is_empty(), "no lid floats over its own building's walls (%d do): %s" % [floating.size(), floating.slice(0, 8)])
	check(by_model > 0, "named house models are measured by their own walls and roof: %d" % by_model)
	check(lifted_green.is_empty(), "every measured roofed model with its roof lifted is told (%d are not): %s" % [lifted_green.size(), lifted_green.slice(0, 8)])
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
	var roof: PackedVector3Array = _faces(plan, ROOF_LAYERS)
	var over: Dictionary[Vector2i, PackedInt32Array] = _triangles_by_column(roof)
	var footprint: Dictionary[Vector2i, bool] = {}
	for point: Vector3 in _samples(roof, COLUMN * 0.5):
		footprint[_column(point, COLUMN)] = true
	var tops: Dictionary[Vector2i, Vector3] = {}
	for point: Vector3 in _samples(_faces(plan, WALL_LAYERS), COLUMN * 0.25):
		var cell: Vector2i = _column(point, COLUMN * 0.5)
		if not tops.has(cell) or point.y > tops[cell].y:
			tops[cell] = point
	var under: Dictionary[Vector2i, float] = {}
	var through: Dictionary[Vector2i, bool] = {}
	for top: Vector3 in tops.values():
		var at: Vector2i = _column(top, COLUMN)
		var span: Vector2 = _roof_at(roof, over.get(at, PackedInt32Array()), top)
		if span.x == INF:
			continue
		if top.y > span.y:
			through[at] = true
		else:
			under[at] = minf(under.get(at, INF), span.x - top.y)
	for at: Vector2i in through:
		under.erase(at)
	if under.is_empty():
		return NAN
	var gaps: Array[float] = []
	for edge: Vector2i in footprint:
		if footprint.has(edge + Vector2i.LEFT) and footprint.has(edge + Vector2i.RIGHT) and footprint.has(edge + Vector2i.UP) and footprint.has(edge + Vector2i.DOWN):
			continue
		var nearest: float = INF
		for across: int in range(-EAVE_REACH, EAVE_REACH + 1):
			for deep: int in range(-EAVE_REACH, EAVE_REACH + 1):
				var at: Vector2i = edge + Vector2i(across, deep)
				if under.has(at):
					nearest = minf(nearest, under[at])
		gaps.append(nearest)
	gaps.sort()
	return gaps[int((gaps.size() - 1) * REACHED)]

func _column(point: Vector3, size: float) -> Vector2i:
	return Vector2i(floori(point.x / size), floori(point.z / size))

func _faces(plan: Dictionary, layers: Array[String]) -> PackedVector3Array:
	var part: Dictionary = plan.duplicate()
	part["placements"] = TypedRead.arr(plan, "placements").filter(func(row: Variant) -> bool:
		var piece: Dictionary = TypedRead.dict_of(row)
		return TypedRead.text(piece, "layer") in layers and TypedRead.text(piece, "only", "near") == "near" \
			and TypedRead.text(piece, "part") != "chimney")
	var body := HouseKitCrown.Pour.new()
	var ground := HouseKitCrown.Pour.new()
	HouseKitCrown.append_plan(part, Vector3.ZERO, body, ground, HouseKitCrown.Panes.new("lid", false))
	var faces := PackedVector3Array()
	for key: String in body.kinds:
		faces.append_array(body.mesh_of(key).get_faces())
	return faces

func _samples(faces: PackedVector3Array, step: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for first: int in range(0, faces.size(), 3):
		var a: Vector3 = faces[first]
		var b: Vector3 = faces[first + 1]
		var c: Vector3 = faces[first + 2]
		var longest: float = maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
		var steps: int = maxi(ceili(longest / step), 1)
		for i: int in steps + 1:
			for j: int in steps + 1 - i:
				points.append(a + (b - a) * (float(i) / steps) + (c - a) * (float(j) / steps))
	return points

func _triangles_by_column(faces: PackedVector3Array) -> Dictionary[Vector2i, PackedInt32Array]:
	var over: Dictionary[Vector2i, PackedInt32Array] = {}
	for first: int in range(0, faces.size(), 3):
		var box := AABB(faces[first], Vector3.ZERO).expand(faces[first + 1]).expand(faces[first + 2])
		var from: Vector2i = _column(box.position, COLUMN)
		var to: Vector2i = _column(box.end, COLUMN)
		for x: int in range(from.x, to.x + 1):
			for z: int in range(from.y, to.y + 1):
				var held: PackedInt32Array = over.get(Vector2i(x, z), PackedInt32Array())
				held.append(first)
				over[Vector2i(x, z)] = held
	return over

func _roof_at(faces: PackedVector3Array, firsts: PackedInt32Array, point: Vector3) -> Vector2:
	var span := Vector2(INF, -INF)
	var from := Vector3(point.x, -100.0, point.z)
	for first: int in firsts:
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.UP, faces[first], faces[first + 1], faces[first + 2])
		if hit != null:
			span = Vector2(minf(span.x, (hit as Vector3).y), maxf(span.y, (hit as Vector3).y))
	return span

func _lifted(plan: Dictionary, lift: float) -> Dictionary:
	var raised: Dictionary = plan.duplicate(true)
	for row_v: Variant in TypedRead.arr(raised, "placements"):
		var row: Dictionary = TypedRead.dict_of(row_v)
		if TypedRead.text(row, "layer") in ROOF_LAYERS:
			var origin: Array = TypedRead.arr(row, "origin")
			row["origin"] = [origin[0], float(str(origin[1])) + lift, origin[2]]
	return raised

func _a_roof_floating_over_its_own_walls_is_told() -> void:
	var seated: float = _roof_gap(_made_house())
	var raised: float = _roof_gap(_lifted(_made_house(), LIFT))
	check(not is_nan(seated) and not _floats(seated, 1.0), "a made-up house whose gabled roof sits on its walls, a chimney through it, does not float: %.2f" % seated)
	check(not is_nan(raised) and _floats(raised, 1.0), "the same house with its roof lifted over its walls is told, chimney or no: %.2f" % raised)

func _made_house() -> Dictionary:
	var rows: Array = []
	for z: float in [-2.0, 2.0]:
		rows.append({"layer": "walls", "origin": [0.0, 1.0, z], "size": [6.0, 2.0, 0.4]})
	for x: float in [-2.8, 2.8]:
		for z: float in [-1.5, -0.5, 0.5, 1.5]:
			var top: float = 2.0 + (1.5 - absf(z)) * tan(deg_to_rad(30.0))
			rows.append({"layer": "wall", "origin": [x, top * 0.5, z], "size": [0.4, top, 1.0]})
	rows.append({"layer": "wall", "origin": [2.8, 2.25, 0.5], "size": [0.6, 4.5, 0.6]})
	for side: float in [-1.0, 1.0]:
		rows.append({"layer": "roof", "origin": [0.0, 2.0 + 0.8 * tan(deg_to_rad(30.0)) + 0.1, 1.2 * side],
			"size": [6.4, 0.2, 2.8], "pitch": 30.0 * side})
	return {"placements": rows}

func body_parts(id: String, layer: String) -> Array:
	return TypedRead.arr(TypedRead.dict(BuildingIndex.tower_bodies(), id), "placements").filter(
			func(part: Variant) -> bool: return str((part as Dictionary).get("layer", "")) == layer)

func walled(id: String) -> bool:
	return body_parts(id, "wall").any(func(part: Variant) -> bool: return is_wall(part as Dictionary))

func is_wall(part: Dictionary) -> bool:
	return str(part.get("part", "")) in ["tower_wall", "tower_broken"]

func box_of(part: Dictionary) -> AABB:
	var origin: Array = TypedRead.arr(part, "origin")
	var size := Vector3(float(str(TypedRead.arr(part, "size")[0])), float(str(TypedRead.arr(part, "size")[1])), float(str(TypedRead.arr(part, "size")[2])))
	return AABB(Vector3(float(str(origin[0])), float(str(origin[1])), float(str(origin[2]))) - size * 0.5, size)

func wall_boxes(id: String) -> Array[AABB]:
	var boxes: Array[AABB] = []
	for part: Variant in body_parts(id, "wall"):
		if is_wall(part as Dictionary):
			boxes.append(box_of(part as Dictionary))
	return boxes

func stands_within(layout: MapLayout, body: String, room: String) -> bool:
	var walls: Array[AABB] = wall_boxes(body)
	var around: AABB = walls[0]
	for box: AABB in walls:
		around = around.merge(box)
	var apart: Vector2 = (layout.centre_of(room) - layout.centre_of(body)) * Grid.SIZE
	return around.has_point(Vector3(apart.x, around.get_center().y, -apart.y))

func wall_shortfall(id: String) -> float:
	var under: float = INF
	for part: Variant in body_parts(id, "roof"):
		under = minf(under, box_of(part as Dictionary).position.y)
	if under == INF:
		return 0.0
	var walls: Array[AABB] = wall_boxes(id)
	var reach := Vector2.ZERO
	for box: AABB in walls:
		reach = reach.max(Vector2(absf(box.get_center().x), absf(box.get_center().z)))
	var sides: Dictionary = {}
	for box: AABB in walls:
		var at: Vector3 = box.get_center()
		var east_west: bool = absf(at.x) / maxf(reach.x, 0.1) > absf(at.z) / maxf(reach.y, 0.1)
		var side := Vector2(signf(at.x), 0.0) if east_west else Vector2(0.0, signf(at.z))
		if not sides.has(side):
			sides[side] = []
		(sides[side] as Array).append(box)
	var worst: float = 0.0
	for side: Vector2 in sides:
		var column: Array = sides[side]
		column.sort_custom(func(a: AABB, b: AABB) -> bool: return a.position.y < b.position.y)
		var top: float = MapRoof.CLEARANCE
		for box: AABB in column:
			if box.position.y <= top + TOLERANCE:
				top = maxf(top, box.end.y)
		worst = maxf(worst, under - top)
	return worst
