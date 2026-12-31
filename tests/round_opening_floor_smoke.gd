# tier: map
extends "res://tests/test_support.gd"

const RAILED: String = "48"
const SINGLES: int = 2
const FLOOR_NEAR: float = 0.03
const SEAM: float = 0.0005

var failed: bool = false

func run() -> void:
	made_floors()
	var loaded: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	var map: MapCatalogue = loaded.catalogue
	DiscoveryPolicy.of(map).enabled = false
	var tried: Array[String] = [RAILED]
	var singles: Array[String] = []
	for id: String in map.room_table.ids():
		if singles.size() >= SINGLES:
			break
		if map.exits_of(id).has("down") and map.layout.dims_of(id) == Vector2.ONE and str(anchor_of(map, id).get("way", "")) == "winding":
			var floor: RoomFloor = RoomFloor.of(map, loaded.overlay, id, DiscoveryPolicy.of(map))
			if floor.down_round and floor.down_hole.has_area() and floor.input.has("relief"):
				singles.append(id)
	check(singles.size() >= SINGLES, "single-cell stairs on a shaped floor are found: %s" % [singles])
	print("Round openings: %s" % [tried + singles])
	for id: String in tried + singles:
		baked_floor(map, loaded.overlay, id)
	end_test(1 if failed else 0)

func anchor_of(map: MapCatalogue, id: String) -> Dictionary:
	return RoomAnchors.placed_ways(map, id, ["down"] as Array[String]).get("down", {})

func baked_floor(map: MapCatalogue, overlay: MapOverlay, id: String) -> void:
	var floor: RoomFloor = RoomFloor.of(map, overlay, id, DiscoveryPolicy.of(map))
	var sink: RoomSink = floor.produce()
	sink.to_emit()
	var arrays: Array = sink.of_part(RoomSink.GROUND)[0]["arrays"]
	var anchor: Dictionary = anchor_of(map, id)
	var axis: Vector3 = WayShape.in_room("down", anchor, Vector3.ZERO)
	check(floor.down_hole.get_center().distance_to(Vector2(axis.x, axis.z)) < 0.01, "%s: the opening lies round the stair's axis" % id)
	var rim: float = WayShape.hole(anchor).size.x * 0.5
	var outside: PackedVector3Array = WayShape.grand_well_posts(WayShape.size_of(anchor), float(anchor.get(WayShape.REACH, 0.0)))
	check(id != RAILED or not outside.is_empty(), "%s: a rail stands round its well" % id)
	for k: int in GroundProducer.ROUND_SIDES:
		outside.append(WayShape.grand_spoke(k, false) * (rim + 0.05))
		var within: Vector3 = WayShape.in_room("down", anchor, WayShape.grand_spoke(k + 0.5, false) * (rim - 0.15))
		check(is_nan(height_at(arrays, Vector2(within.x, within.z))), "%s: the well is open inside its rim at %s" % [id, within])
	for local: Vector3 in outside:
		var at: Vector3 = WayShape.in_room("down", anchor, local)
		var spot := Vector2(at.x, at.z)
		var height: float = height_at(arrays, spot)
		var wanted: float = GroundHeight.room_ground_at(floor.input["relief"], floor.input["edge"], spot)
		check(not is_nan(height) and absf(height - wanted) < FLOOR_NEAR, "%s: floor lies round the well at %s: %.3f, not %.3f" % [id, local, height, wanted])

func made_floors() -> void:
	var hole := Rect2(1.9, -5.1, 3.2, 3.2)
	var relief := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	relief.resize(ReliefMaths.LIFT_AT + 10)
	for k: int in 9:
		relief[ReliefMaths.LIFT_AT + k] = [0.0, 1.5, 0.4, 2.2, 0.7, 1.9, 0.3, 1.1, 2.5][k]
	var square: Array = GroundProducer.relief_arrays(relief, [hole] as Array[Rect2], 0.0, PackedFloat32Array(), PackedFloat32Array())
	var rounded: Array = GroundProducer.relief_arrays(relief, [hole] as Array[Rect2], 0.0, PackedFloat32Array(), PackedFloat32Array(), [hole])
	var points: PackedVector3Array = rounded[Mesh.ARRAY_VERTEX]
	check((rounded[Mesh.ARRAY_NORMAL] as PackedVector3Array).size() == points.size() and (rounded[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).size() == points.size(),
		"every point of a sloped floor has a normal and a shade")
	var sloped: bool = false
	for k: int in 200:
		var share: float = (k + 0.5) / 200.0
		for side: Array in [[Vector2(hole.position.x, 0.0), Vector2.RIGHT], [Vector2(hole.end.x, 0.0), Vector2.LEFT]]:
			var on := Vector2((side[0] as Vector2).x, hole.position.y + hole.size.y * share)
			var out: float = height_at(square, on - (side[1] as Vector2) * 0.0002)
			var inside: float = height_at(rounded, on + (side[1] as Vector2) * 0.0002)
			sloped = sloped or absf(out) > 0.1
			if not is_nan(inside):
				check(absf(out - inside) < SEAM + 0.0005, "no step at the join at %s: %.4f and %.4f" % [on, out, inside])
	check(sloped, "the made floor slopes at the join")
	var up: bool = true
	var indices: PackedInt32Array = rounded[Mesh.ARRAY_INDEX]
	for i: int in range(0, indices.size(), 3):
		up = up and (points[indices[i + 1]] - points[indices[i]]).cross(points[indices[i + 2]] - points[indices[i]]).y < 0.0
	check(up, "every face of the floor is wound face up")

func height_at(arrays: Array, at: Vector2) -> float:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i: int in range(0, indices.size(), 3):
		var a: Vector3 = points[indices[i]]
		var b: Vector3 = points[indices[i + 1]]
		var c: Vector3 = points[indices[i + 2]]
		if at.x < minf(a.x, minf(b.x, c.x)) or at.x > maxf(a.x, maxf(b.x, c.x)) or at.y < minf(a.z, minf(b.z, c.z)) or at.y > maxf(a.z, maxf(b.z, c.z)):
			continue
		var into := Vector2(b.x - a.x, b.z - a.z)
		var over := Vector2(c.x - a.x, c.z - a.z)
		var whole: float = into.cross(over)
		if absf(whole) < 1e-9:
			continue
		var from := at - Vector2(a.x, a.z)
		var u: float = from.cross(over) / whole
		var v: float = into.cross(from) / whole
		if u >= -1e-5 and v >= -1e-5 and u + v <= 1.0 + 1e-5:
			return a.y + u * (b.y - a.y) + v * (c.y - a.y)
	return NAN
