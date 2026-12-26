# tier: map
extends "res://tests/way_models_walk_smoke.gd"

const EDGE_STRIP: float = 2.0

func measure_front(catalogue: MapCatalogue, made: LocalSpaceRoot, fronts: Array[String], walls: Array[String], told: Array[String], outside: Array[String]) -> void:
	super(catalogue, made, fronts, walls, told, outside)
	var icon: PortalIcon = made.icon
	var way: Dictionary = made.entry
	var room: String = str(way.get("room", ""))
	var side: int = MapLayout.HORIZONTAL.find(str(way.get("dir", "")))
	if icon == null or side < 0 or not catalogue.room_table.has(room):
		return
	var box: AABB = ModelFooting.bounds(icon)
	if box.size == Vector3.ZERO:
		return
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(room)
	var in_room: Transform3D = RectIndex.room_transform(layout, room, frame, Vector3i.ZERO)
	var door: Vector3 = PortalIcon.front_door(icon, box)[0]
	var leaf: float = leaf_middle(icon)
	if is_finite(leaf):
		door.x = leaf
	var drawn: Vector3 = in_room.affine_inverse() * (made.transform * icon.transform * door)
	var window: Vector3 = baked_window(catalogue, room, side)
	if not window.is_finite():
		return
	var scale: float = in_room.basis.get_scale()[0 if side % 2 == 1 else 2]
	var shift: float = along(window - drawn, side)
	var move: Vector3 = in_room.basis * (Vector3(shift, 0.0, 0.0) if side % 2 == 1 else Vector3(0.0, 0.0, shift))
	var world: Transform3D = made.transform * icon.transform
	var before: Rect2 = flat(world, box)
	var after := Rect2(before.position + Vector2(move.x, move.z), before.size)
	var newly: Array[String] = []
	var roads: Array[String] = []
	for other: String in catalogue.room_table.ids():
		if other == room or layout.frame_of(other) != frame:
			continue
		var there: Transform3D = RectIndex.room_transform(layout, other, frame, Vector3i.ZERO)
		if absf(there.origin.y - in_room.origin.y) > Grid.LEVEL_HEIGHT * 0.5 or there.origin.distance_to(in_room.origin) > 80.0:
			continue
		var half: float = Grid.SIZE * 0.5 - EDGE_STRIP
		var core: Rect2 = flat(there, AABB(Vector3(-half, 0.0, -half), Vector3(half * 2.0, 0.0, half * 2.0)))
		if after.intersection(core).get_area() > before.intersection(core).get_area() + 0.5:
			newly.append(other)
			if layout.terrain_of(other) == "ROAD":
				roads.append(other)
	var own: Rect2 = flat(in_room, AABB(Vector3(-Grid.SIZE * 0.5, 0.0, -Grid.SIZE * 0.5), Vector3(Grid.SIZE, 0.0, Grid.SIZE)))
	var axis: int = 0 if absf(move.x) >= absf(move.z) else 1
	var over_before: float = maxf(0.0, maxf(own.position[axis] - before.position[axis], before.end[axis] - own.end[axis]))
	var over_after: float = maxf(0.0, maxf(own.position[axis] - after.position[axis], after.end[axis] - own.end[axis]))
	var record: Dictionary = layout.space(StringName(str(way.get("space", made.space))))
	print("SHIFT|%s" % JSON.stringify({"room": room, "dir": str(way.get("dir", "")), "space": str(made.space), "leaf": is_finite(leaf), "shift": shift * scale,
			"plot_over": over_after - over_before, "cores": newly, "roads": roads, "icon": str(record.get("icon", "")), "hand": str(record.get("origin", "")),
			"row": icon.get_meta(BuildingFront.META, {}), "model": str(icon.get_meta("model", "")).get_file()}))

static func flat(at: Transform3D, box: AABB) -> Rect2:
	var placed: AABB = at * box
	return Rect2(placed.position.x, placed.position.z, placed.size.x, placed.size.z)
