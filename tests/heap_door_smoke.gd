# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const HEAPS: Array[String] = ["heap", "boulder", "plug"]
const LIES_LOW: float = 1.6
const LANE_LEAST: float = 0.6
const FLOOR_SLACK: float = 0.1
const IN_ROCK: float = 0.3
const STONE_LEAST: float = 0.6
const SHUT_SHOWS: int = 5
const STRETCHED: float = 1.5
const FLAT_SHARE: float = 0.25
const FLAT_SLACK: float = 0.02
const OPENING: float = 0.85
const RAYS := Vector2i(17, 25)
const SILL: float = 0.1
const FAR: float = 20.0

var map: MapCatalogue
var overlay: MapOverlay

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	map = loaded["catalogue"]
	overlay = loaded["overlay"]
	var policy := DiscoveryPolicy.of(map)
	var shell: TileStore = TileStore.of(map)
	var tally: Dictionary = {}
	var shown_shut: Array[String] = []
	var standing: Array[String] = []
	var hovering: Array[String] = []
	var in_rock: Array[String] = []
	var in_way: Array[String] = []
	var bare: Array[String] = []
	var few: Array[String] = []
	var stretched: Array[String] = []
	var flat: Array[String] = []
	var open_through: Array[String] = []
	var rows := WayRecords.sides(map)
	for key: String in rows:
		var row := TypedRead.dict(rows, key)
		var kind: String = TypedRead.text(TypedRead.dict(row, "leaf"), "kind")
		if not kind in HEAPS:
			continue
		var faces := TypedRead.dict(row, "faces")
		for f: String in faces:
			var face := TypedRead.dict(faces, f)
			var room := TypedRead.text(face, "room")
			var direction := TypedRead.text(face, "dir")
			if not WayObject.hangs_leaf(row, f) or not map.room_table.has(room):
				continue
			var shelled: bool = not shell.door_leaf(room, direction).is_empty() and shell.door_clear(room, direction).x > 0.0
			if not shelled and kind != "heap":
				continue
			var named := "%s %s (%s%s)" % [room, direction, kind, ", shell" if shelled else ""]
			var group := "%s%s" % [kind, " shell" if shelled else ""]
			tally[group] = int(tally.get(group, 0)) + 1
			policy.configure(map, {}, true)
			policy.visit(room)
			var view := MapRoomView.new()
			root.add_child(view)
			view.build_map_room(map, overlay, room)
			view.transform = RectIndex.room_transform(map.layout, room, map.layout.frame_of(room))
			await process_frame
			if WayObject.covered(row, f) and laid_stones(view, direction).size() > 0:
				shown_shut.append(named)
			policy.learn(room, direction)
			await process_frame
			if laid_stones(view, direction).size() > 0:
				shown_shut.append(named + ", found")
			if shelled:
				judge_shut(view, direction, shell.door_clear(room, direction), named, stretched, flat, open_through)
			WayObject.hold_open(view, true)
			await process_frame
			for way: WayObject in WayObject.of_view(view):
				if way.direction() != direction:
					continue
				way.still_leaves()
				for leaf: MeshInstance3D in WayObject.hung_leaves(way):
					WayLid.turn_leaf(view, Door.of(leaf).open_angle, leaf)
				judge(view, way, named, standing, hovering, in_rock, in_way, bare)
			var big: int = stones_of_size(view, direction)
			if big < SHUT_SHOWS:
				few.append("%s: %d" % [named, big])
			view.free()
	policy.configure(map, {}, false)
	print("heap_door_smoke: shut in a shell: stretched %d, a flat face %d, seen through %d" % [stretched.size(), flat.size(), open_through.size()])
	check(stretched.is_empty(), "shut, the heap is stones in their own proportions: %d are stretched, e.g. %s" % [stretched.size(), stretched.slice(0, 8)])
	check(flat.is_empty(), "shut, neither side of the heap is a flat face: %d are, e.g. %s" % [flat.size(), flat.slice(0, 8)])
	check(open_through.is_empty(), "shut, the heap closes the opening: %d do not, e.g. %s" % [open_through.size(), open_through.slice(0, 8)])
	print("heap_door_smoke: faces by kind %s; shown while shut %d, standing as one piece %d, hovering %d, in rock %d, in the way %d, no stones %d, fewer stones than shut %d"
		% [tally, shown_shut.size(), standing.size(), hovering.size(), in_rock.size(), in_way.size(), bare.size(), few.size()])
	check(not tally.is_empty(), "the map has doors made of a heap of stones")
	check(shown_shut.is_empty(), "shut, no stones lie laid out: %s" % [shown_shut.slice(0, 8)])
	check(standing.is_empty(), "open, no heap stands as one piece: %d do, e.g. %s" % [standing.size(), standing.slice(0, 8)])
	check(bare.is_empty(), "open, the stones lie at the side of the way: %d have none, e.g. %s" % [bare.size(), bare.slice(0, 8)])
	check(few.is_empty(), "open, about as many stones lie as the shut heap shows: %d faces do not, e.g. %s" % [few.size(), few.slice(0, 8)])
	check(hovering.is_empty(), "every stone lies on the ground or on another: %d do not, e.g. %s" % [hovering.size(), hovering.slice(0, 8)])
	check(in_rock.is_empty(), "no stone stands in the wall: %d do, e.g. %s" % [in_rock.size(), in_rock.slice(0, 8)])
	check(in_way.is_empty(), "the way is free: %d are not, e.g. %s" % [in_way.size(), in_way.slice(0, 8)])
	end_test(0)

func laid_stones(view: MapRoomView, direction: String) -> Array[Node]:
	var out: Array[Node] = []
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction:
			for pile: Node in way.find_children("DoorPile*", "Node3D", true, false):
				if (pile as Node3D).is_visible_in_tree():
					out.append_array(pile.get_children())
	return out

func stones_of_size(view: MapRoomView, direction: String) -> int:
	var count: int = 0
	for node: Node in laid_stones(view, direction):
		var stone := node as MeshInstance3D
		if stone == null or stone.mesh == null:
			continue
		var box: AABB = stone.global_transform * stone.mesh.get_aabb()
		if maxf(box.size.x, box.size.z) >= STONE_LEAST:
			count += 1
	return count

func judge_shut(view: MapRoomView, direction: String, clear: Vector3, named: String, stretched: Array[String], flat: Array[String],
		open_through: Array[String]) -> void:
	for way: WayObject in WayObject.of_view(view):
		if way.direction() != direction:
			continue
		for leaf: MeshInstance3D in WayObject.hung_leaves(way):
			var door: Door = Door.of(leaf)
			var most: float = door.stretch[door.stretch.max_axis_index()] / door.stretch[door.stretch.min_axis_index()]
			if most > STRETCHED:
				stretched.append("%s: %.1f" % [named, most])
			var faces := PackedVector3Array()
			gather(leaf, door.frame.affine_inverse() * leaf.transform, faces)
			var shape := TriangleMesh.new()
			shape.create_from_faces(faces)
			for from: float in [-1.0, 1.0]:
				var depths := PackedFloat32Array()
				var through: int = 0
				for k: int in range(RAYS.x):
					for j: int in range(RAYS.y):
						var at := Vector3(lerpf(-OPENING, OPENING, k / float(RAYS.x - 1)) * clear.x,
								lerpf(SILL, OPENING * clear.y, j / float(RAYS.y - 1)), from * FAR)
						var hit: Dictionary = shape.intersect_ray(at, Vector3(0.0, 0.0, -from))
						if hit.is_empty():
							through += 1
						else:
							depths.append((hit["position"] as Vector3).z)
				if through > 0:
					open_through.append("%s: %d rays" % [named, through])
				depths.sort()
				var level: int = 0
				var first: int = 0
				for last: int in range(depths.size()):
					while depths[last] - depths[first] > FLAT_SLACK:
						first += 1
					level = maxi(level, last - first + 1)
				if level > FLAT_SHARE * RAYS.x * RAYS.y:
					flat.append("%s: %d of %d" % [named, level, RAYS.x * RAYS.y])

func gather(node: Node3D, local: Transform3D, faces: PackedVector3Array) -> void:
	var piece := node as MeshInstance3D
	if piece != null and piece.mesh != null:
		for point: Vector3 in piece.mesh.get_faces():
			faces.append(local * point)
	for child: Node in node.get_children():
		if child is Node3D:
			gather(child as Node3D, local * (child as Node3D).transform, faces)

func judge(view: MapRoomView, way: WayObject, named: String, standing: Array[String], hovering: Array[String], in_rock: Array[String],
		in_way: Array[String], bare: Array[String]) -> void:
	var node := way.get_node_or_null(WayObject.LEAF_NODE) as Node3D
	if node == null:
		bare.append(named)
		return
	var into_view: Transform3D = view.global_transform.affine_inverse()
	var into_way: Transform3D = node.global_transform.affine_inverse()
	var boxes: Array[AABB] = []
	var stones: Array[MeshInstance3D] = []
	for found: Node in node.find_children("*", "MeshInstance3D", true, false):
		var stone := found as MeshInstance3D
		if stone.is_visible_in_tree() and stone.mesh != null and stone.name != &"DoorVines" and not stone.name.begins_with("DoorShoulder"):
			stones.append(stone)
			boxes.append(into_view * stone.global_transform * stone.mesh.get_aabb())
	if stones.is_empty():
		bare.append(named)
		return
	var field: CaveRoomField = CaveRoomField.of(view)
	var judged: Dictionary = {}
	for k: int in range(stones.size()):
		var box: AABB = boxes[k]
		var middle: Vector3 = box.get_center()
		var local: AABB = into_way * stones[k].global_transform * stones[k].mesh.get_aabb()
		if box.size.y > LIES_LOW:
			judged["standing"] = "%.1f high" % box.size.y
		var foot: Vector3 = local.get_center()
		foot.y = RoomDoors.ground_at(view, node, Transform3D.IDENTITY, foot)
		var floor_y: float = field.floor_at(middle.x, middle.z) if field != null else (into_view * node.global_transform * foot).y
		var held: bool = box.position.y <= floor_y + FLOOR_SLACK
		for other: int in range(stones.size()):
			var under: AABB = boxes[other]
			if other != k and under.position.y < box.position.y and under.end.y >= box.position.y \
					and under.position.x < box.end.x and under.end.x > box.position.x and under.position.z < box.end.z and under.end.z > box.position.z:
				held = true
		if not held:
			judged["hovering"] = "foot %.2f, floor %.2f" % [box.position.y, floor_y]
		if field != null and field.depth_at(middle.x, middle.z) < minf(box.size.x, box.size.z) * IN_ROCK:
			judged["in_rock"] = "depth %.2f, stone %.2f wide" % [field.depth_at(middle.x, middle.z), box.size.x]
		if local.position.x < LANE_LEAST and local.end.x > -LANE_LEAST:
			judged["in_way"] = "from %.2f to %.2f across" % [local.position.x, local.end.x]
	var lists: Dictionary = {"standing": standing, "hovering": hovering, "in_rock": in_rock, "in_way": in_way}
	for what: String in judged:
		var list: Array[String] = lists[what]
		list.append("%s: %s" % [named, judged[what]])
