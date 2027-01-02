# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const CeilingShaft = preload("res://src/runtime/rooms/ceiling_shaft.gd")
const FORGE: String = "119144"
const EACH: int = 8
const WALKER: float = 2.0
const DIM_LEAST: float = 0.25
const DIM_MOST: float = 0.5
const EVEN: float = 0.01
const SEATS: Array[float] = [0.1, 0.5, 0.9]

class Lid:
	var height: float = INF
	var tone: float = 1.0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var laid: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	if not laid.error.is_empty():
		end_test(1)
		return
	var index := BuildingIndex.new()
	index.configure(laid.catalogue)
	var stairs: int = 0
	var looked: int = 0
	var under: int = 0
	var low: Array[String] = []
	var holed: Array[String] = []
	var lit: Array[String] = []
	var black: Array[String] = []
	var dimmed: Array[String] = []
	var open: Array[String] = []
	var smeared: Array[String] = []
	var faded: Array[String] = []
	var poking: Array[String] = []
	var forge: bool = false
	for id: String in laid.catalogue.room_table.ids():
		if laid.catalogue.room_table.leads(id, "up").is_empty():
			continue
		stairs += 1
		if stairs % EACH != 0 and id != FORGE:
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(laid.catalogue, laid.overlay, id, index)
		var plan: Dictionary = RoomCeiling.plan_for(view, laid.catalogue, laid.overlay)
		var hole: Rect2 = plan["room_hole"]
		if not hole.has_area() or str(plan["kind"]).is_empty() or CaveRoomField.takes_ceiling(view):
			view.free()
			continue
		var ceiling: MeshInstance3D = RoomCeiling.build(view, laid.catalogue, laid.overlay)
		if ceiling.mesh == null:
			ceiling.free()
			view.free()
			continue
		looked += 1
		forge = forge or id == FORGE
		var up: Dictionary = view.anchors["exit:up"]
		var head: float = WayShape.top_of(up, "up")
		var lids: Array[Lid] = []
		for x: float in SEATS:
			for z: float in SEATS:
				lids.append(lid_over(ceiling, hole.position + hole.size * Vector2(x, z), TypedRead.num(plan, "edge") * TypedRead.num(plan, "scale", 1.0)))
		if str(plan["kind"]) == RoomCeiling.TIMBER:
			var grain: Vector2i = grain_of(ceiling.mesh)
			if grain.x > 0:
				faded.append(id)
			if grain.y > 0:
				smeared.append("%s: %d faces" % [id, grain.y])
		var roofed: bool = covered_above(laid.catalogue, id)
		var foot: float = foot_tone(ceiling, hole, lids)
		if not roofed:
			open.append(id)
		var nearest: float = INF
		for lid: Lid in lids:
			nearest = minf(nearest, lid.height)
			if lid.height == INF and not id in holed:
				holed.append(id)
			if lid.height == INF:
				continue
			var share: float = lid.tone / foot
			if roofed and share > DIM_MOST and not id in lit:
				lit.append(id)
			if roofed and share < DIM_LEAST and not id in black:
				black.append(id)
			if not roofed and share < DIM_MOST and not id in dimmed:
				dimmed.append(id)
		if buried(laid.catalogue, view):
			under += 1
			if nearest < head + WALKER - 0.05:
				low.append("%s %.2f over %.2f" % [id, nearest, head])
		elif TypedRead.num(plan, "cap", INF) < INF and nearest > maxf(Grid.LEVEL_HEIGHT, head + 0.5) * 1.3:
			poking.append("%s %.2f" % [id, nearest])
		ceiling.free()
		view.free()
	print("ways up looked at: %d, of them from one buried room to another: %d, into the open: %s, shafts of boards that fade: %s" % [looked, under, open, faded])
	check(open.size() > 8 and not faded.is_empty(), "The map has stairs into the open and shafts of boards to look at")
	check(looked > 50 and under > 20 and forge, "The map has stairs of both sorts to look at, the forge's among them")
	check(low.is_empty(), "A walker stands upright on the top step where rock hides the rooms from each other: %d not, %s" % [low.size(), low.slice(0, 6)])
	check(holed.is_empty(), "No opening over a stair looks out of the world: %s" % [holed.slice(0, 6)])
	check(lit.is_empty(), "The opening over a stair to a roofed room goes up into dim light, not to a lit slab: %d do not, %s" % [lit.size(), lit.slice(0, 6)])
	check(black.is_empty(), "The opening over a stair to a roofed room is dim, not black: %d are, %s" % [black.size(), black.slice(0, 6)])
	check(dimmed.is_empty(), "The opening over a stair into the open is not dim: %d are, %s" % [dimmed.size(), dimmed.slice(0, 6)])
	check(smeared.is_empty(), "A fading board keeps its grain in one place over each face: %s" % [smeared.slice(0, 6)])
	check(poking.is_empty(), "A shaft stays out of a room that is drawn with the one below: %s" % [poking.slice(0, 6)])
	unfound(laid, index)
	described()
	end_test()

func unfound(laid: BakedMapLoad.Loaded, index: BuildingIndex) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(laid.catalogue)
	var was: bool = policy.enabled
	policy.enabled = true
	var told: Array[String] = []
	var seen: int = 0
	for id: String in laid.catalogue.room_table.ids():
		if laid.catalogue.room_table.leads(id, "up").is_empty() or not policy.way_unknown(laid.catalogue, id, "up"):
			continue
		seen += 1
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(laid.catalogue, laid.overlay, id, index)
		var plan: Dictionary = RoomCeiling.plan_for(view, laid.catalogue, laid.overlay)
		if TypedRead.flag(plan, "shaft_dim") or TypedRead.num(plan, "shaft_top", 0.0) > 0.0:
			told.append(id)
		view.free()
	policy.enabled = was
	print("rooms with an unfound way up: ", seen)
	check(seen > 0 and told.is_empty(), "No ceiling tells of a way that is not found: %d do" % told.size())

func described() -> void:
	var map := MapCatalogue.new()
	map.index_room(made_room("low", 0, "up", "high"))
	map.index_room(made_room("high", 1, "down", "low"))
	BakedFixture.room_rows(map, {"low": made_sky(), "high": made_sky()})
	BakedEdges.of(map).doors = EdgeDoors.of_table({EdgeDoors.SECTION: {"low:up": {"described": true}}})
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {"low|high": {"faces": {
		"a": {"room": "low", "far": "high", "dir": "up", "exit": true, "secret": true},
		"b": {"room": "high", "far": "low", "dir": "down", "exit": true, "secret": true}}}}
	map.set_meta(WayRecords.HELD, file)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.enabled = true
	var view := MapRoomView.new()
	view.id = "low"
	view.sky = BakedRooms.UNDERGROUND
	var up: Dictionary = {"at": [0.0, 0.0], "way": "stair", "reach": 4.0}
	check(policy.way_unknown(map, "low", "up") and not policy.vertical_way_hidden(map, "low", "up"), "The made-up way is described and not found")
	check(not CeilingShaft.into_dim(view, map), "The ceiling under a described way that is not found has no dim shaft")
	check_eq(CeilingShaft.rise_over(view, map, up, 1.0), 0.0, "The ceiling under a described way that is not found is no higher")
	policy.learn("low", "up")
	check(CeilingShaft.into_dim(view, map), "The shaft over the same way is dim once it is found")
	check(CeilingShaft.rise_over(view, map, up, 1.0) > 0.0, "The shaft over the same way rises once it is found")
	view.free()

func made_room(id: String, level: int, direction: String, to: String) -> Dictionary:
	return {"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [0, 0, level], "fields": {"terrain": ["INDOORS"]},
		"exits": {direction: {"flags": ["EXIT"], "outgoing": [to]}}}

func made_sky() -> Dictionary:
	return {"sky": BakedRooms.UNDERGROUND, "look_sky": BakedRooms.UNDERGROUND}

func covered_above(map: MapCatalogue, id: String) -> bool:
	return map.room_table.leads(id, "up").all(func(other: String) -> bool: return BakedRooms.look_sky(map, other) != BakedRooms.OPEN)

func grain_of(mesh: Mesh) -> Vector2i:
	var found := Vector2i.ZERO
	for part: int in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(part)
		var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var flags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(tones.size()))
		for t: int in range(0, order.size() - 2, 3):
			var reds: Array[float] = []
			var shifts: Array[float] = []
			for k: int in range(3):
				reds.append(tones[order[t + k]].r)
				shifts.append(tones[order[t + k]].r + flags[order[t + k]].y)
			found.x += int(reds.max() - reds.min() > EVEN)
			found.y += int(shifts.max() - shifts.min() > EVEN)
	return found

func buried(map: MapCatalogue, view: MapRoomView) -> bool:
	var frame: StringName = map.layout.frame_of(view.id)
	if StoreyRead.below_shown(map.layout, frame) or TypedRead.dict(map.layout.space(frame), "entry").has("hillside"):
		return false
	var rooms: Array[String] = [view.id]
	rooms.append_array(map.room_table.leads(view.id, "up"))
	for other: String in RectIndex.above(map.layout, view.id):
		rooms.append(other)
	return rooms.all(func(id: String) -> bool: return BakedRooms.look_sky(map, id) == BakedRooms.UNDERGROUND)

func foot_tone(ceiling: MeshInstance3D, hole: Rect2, lids: Array[Lid]) -> float:
	var head: float = lids.map(func(lid: Lid) -> float: return lid.height).max()
	var lowest: float = INF
	var tone: float = 1.0
	var around: Rect2 = hole.grow(0.01)
	for part: int in range(ceiling.mesh.get_surface_count()):
		var arrays: Array = ceiling.mesh.surface_get_arrays(part)
		var points: PackedVector3Array = ceiling.transform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		for t: int in range(0, order.size() - 2, 3):
			var held: Array[Vector3] = [points[order[t]], points[order[t + 1]], points[order[t + 2]]]
			if not held.all(func(at: Vector3) -> bool: return around.has_point(Vector2(at.x, at.z)) and on_rim(at, hole)) \
				or not held.any(func(at: Vector3) -> bool: return absf(at.y - head) < 0.01):
				continue
			for k: int in range(3):
				if held[k].y < lowest and not tones.is_empty():
					lowest = held[k].y
					tone = tones[order[t + k]].get_luminance()
	return tone

func on_rim(at: Vector3, hole: Rect2) -> bool:
	return minf(minf(absf(at.x - hole.position.x), absf(at.x - hole.end.x)), minf(absf(at.z - hole.position.y), absf(at.z - hole.end.y))) < 0.01

func lid_over(ceiling: MeshInstance3D, at: Vector2, from: float) -> Lid:
	var found := Lid.new()
	for part: int in range(ceiling.mesh.get_surface_count()):
		var arrays: Array = ceiling.mesh.surface_get_arrays(part)
		var points: PackedVector3Array = ceiling.transform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		for t: int in range(0, order.size() - 2, 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(at.x, from - 1.0, at.y), Vector3.UP, points[order[t]], points[order[t + 1]], points[order[t + 2]])
			if hit is Vector3 and (hit as Vector3).y < found.height:
				found.height = (hit as Vector3).y
				found.tone = tones[order[t]].get_luminance() if not tones.is_empty() else 1.0
	return found
