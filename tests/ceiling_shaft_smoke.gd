# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const FORGE: String = "119144"
const EACH: int = 8
const WALKER: float = 2.0
const DARK: float = 0.15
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
		var nearest: float = INF
		for lid: Lid in lids:
			nearest = minf(nearest, lid.height)
			if lid.height == INF and not id in holed:
				holed.append(id)
			if lid.tone > DARK and not id in lit:
				lit.append(id)
		if buried(laid.catalogue, view):
			under += 1
			if nearest < head + WALKER - 0.05:
				low.append("%s %.2f over %.2f" % [id, nearest, head])
		elif TypedRead.num(plan, "cap", INF) < INF and nearest > maxf(Grid.LEVEL_HEIGHT, head + 0.5) * 1.3:
			poking.append("%s %.2f" % [id, nearest])
		ceiling.free()
		view.free()
	print("ways up looked at: %d, of them from one buried room to another: %d" % [looked, under])
	check(looked > 50 and under > 20 and forge, "The map has stairs of both sorts to look at, the forge's among them")
	check(low.is_empty(), "A walker stands upright on the top step where rock hides the rooms from each other: %d not, %s" % [low.size(), low.slice(0, 6)])
	check(holed.is_empty(), "No opening over a stair looks out of the world: %s" % [holed.slice(0, 6)])
	check(lit.is_empty(), "The opening over a stair goes up into the dark, not to a lit slab: %d do not, %s" % [lit.size(), lit.slice(0, 6)])
	check(poking.is_empty(), "A shaft stays out of a room that is drawn with the one below: %s" % [poking.slice(0, 6)])
	end_test()

func buried(map: MapCatalogue, view: MapRoomView) -> bool:
	var frame: StringName = map.layout.frame_of(view.id)
	if StoreyRead.below_shown(map.layout, frame) or TypedRead.dict(map.layout.space(frame), "entry").has("hillside"):
		return false
	var rooms: Array[String] = [view.id]
	rooms.append_array(map.room_table.leads(view.id, "up"))
	for other: String in RectIndex.above(map.layout, view.id):
		rooms.append(other)
	return rooms.all(func(id: String) -> bool: return BakedRooms.look_sky(map, id) == BakedRooms.UNDERGROUND)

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
