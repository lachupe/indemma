# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const HEAPS: Array[String] = ["heap", "boulder", "plug"]

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	var map: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var policy := DiscoveryPolicy.of(map)
	var shell: TileStore = TileStore.of(map)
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
			policy.configure(map, {}, true)
			policy.visit(room)
			var view := MapRoomView.new()
			root.add_child(view)
			view.build_map_room(map, overlay, room)
			view.transform = RectIndex.room_transform(map.layout, room, map.layout.frame_of(room))
			await process_frame
			policy.learn(room, direction)
			await process_frame
			WayObject.hold_open(view, true)
			await process_frame
			var piles: Array[Node] = []
			for way: WayObject in WayObject.of_view(view):
				if way.direction() == direction:
					piles.append_array(way.find_children("DoorPile*", "Node3D", true, false))
			var stones: int = 0
			var big: int = 0
			for way: WayObject in WayObject.of_view(view):
				if way.direction() != direction:
					continue
				for found: Node in way.find_children("DoorPileStone*", "MeshInstance3D", true, false):
					var stone := found as MeshInstance3D
					var box: AABB = stone.global_transform * stone.mesh.get_aabb()
					stones += 1
					if maxf(box.size.x, box.size.z) >= 0.6:
						big += 1
			var shown: bool = room == "111069" and direction == "north"
			var named := "%s %s (%s) stones %d big %d" % [room, direction, kind, stones, big]
			var old_bare: bool = ["104840 west", "109284 east", "115673 west", "115744 west", "113524 south", "17264 north", "1524 south",
					"16355 south", "17275 north", "6832 north", "8439 south", "98607 north"].has("%s %s" % [room, direction])
			if big < 5 or shown or old_bare:
				tell(view, map, shell, room, direction, named)
			view.free()
	policy.configure(map, {}, false)
	check(true, "probe ran")
	end_test(0)

func tell(view: MapRoomView, map: MapCatalogue, shell: TileStore, room: String, direction: String, named: String) -> void:
	var field: CaveRoomField = CaveRoomField.of(view)
	var side: int = Grid.SIDES.find(direction)
	var clear: Vector3 = shell.door_clear(room, direction)
	print("PROBE %s clear %s exits %s field %s" % [named, clear, map.exits_of(room).keys(), field != null])
	if field == null:
		return
	for way: WayObject in WayObject.of_view(view):
		if way.direction() != direction:
			continue
		var found: Array[Node] = way.find_children("DoorPile", "Node3D", true, false)
		if found.is_empty():
			print("PROBE   no pile")
			continue
		var pile := found[0] as Node3D
		var whole: Transform3D = view.global_transform.affine_inverse() * pile.global_transform
		var reach: float = Vector2(whole.origin.x, whole.origin.z).length()
		var deepest: float = maxf(reach * 0.7, 0.45)
		print("PROBE   mouth %s out %s reach %.2f half %.2f spots %d %d" % [whole.origin, whole.basis.z, reach, clear.x,
				WayRubbleLook.pile_spots(view, field, whole, side, clear.x, -1.0).size(),
				WayRubbleLook.pile_spots(view, field, whole, side, clear.x, 1.0).size()])
		for stone: Node in pile.get_children():
			var local: Vector3 = (stone as Node3D).position
			print("PROBE   stone across %.2f back %.2f up %.2f" % [local.x, -local.z, local.y])
		for hand: float in [-1.0, 1.0]:
			var back: float = 0.45
			while back <= deepest:
				var start: Vector3 = whole * Vector3(0.0, 0.0, -back)
				var least: float = 0.21
				var want: float = maxf(clear.x + 0.6 - least, 0.7 + least)
				var wall: Vector3 = field.against_wall(start, (whole.basis * Vector3(hand, 0.0, 0.0)).normalized(), least, want)
				var got: float = absf((whole.affine_inverse() * wall).x) if wall != Vector3.INF else -1.0
				var why: String = "takes" if got >= 0.7 + least else ("no point 0.21 off a wall (INF)" if got < 0.0 else "wall inside the lane")
				print("PROBE   old rule hand %d back %.2f lane depth %.2f wall at %.2f need %.2f: %s" %
						[int(hand), back, field.depth_at(start.x, start.z), got, 0.7 + least, why])
				back += 0.9
		var along: float = 0.45
		while along <= reach:
			var free: PackedFloat32Array = PackedFloat32Array()
			for hand: float in [-1.0, 1.0]:
				var x: float = 0.0
				while x < 14.0:
					var at: Vector3 = whole * Vector3(hand * x, 0.0, -along)
					if field.depth_at(at.x, at.z) < 0.0:
						break
					x += 0.2
				free.append(x)
			print("PROBE   along %.2f free left %.1f right %.1f" % [along, free[0], free[1]])
			along += 0.5
