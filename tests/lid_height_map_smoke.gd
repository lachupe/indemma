# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const MapSource = preload("res://tests/map_source.gd")

const TOLERANCE: float = 0.1

func run() -> void:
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
			var placed: Transform3D = LidPlacement.of_house(laid.catalogue, cluster, layout.frame_of(anchor), Vector3i.ZERO)
			var lid_scale: float = placed.basis.get_scale().y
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
				if gap > MapRoof.CLEARANCE + TOLERANCE:
					floating.append("%s %s: room %s %s drawn at %.2f under a lid at %.2f, %.2f over its walls" % [key,
						laid.catalogue.room_table.name_of(key), room, laid.catalogue.room_table.name_of(str(room)), own, lid_scale, gap])
					break
	print("lids: %d; rooms drawn lower than full size under them: %d; floating over a room's walls: %d" % [lids, low, floating.size()])
	for line: String in floating:
		print("  " + line)
	check(lids > 500, "the map's lids are measured: %d" % lids)
	check(floating.is_empty(), "no lid floats over its own building's walls (%d do): %s" % [floating.size(), floating.slice(0, 8)])
	end_test(0)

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
