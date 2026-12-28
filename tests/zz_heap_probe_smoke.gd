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
			if room != "9467" or direction != "west":
				continue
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
			if big >= 0 or shown or old_bare:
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
	for way: WayObject in WayObject.of_view(view):
		if way.direction() != direction:
			continue
		var pile := way.find_children("DoorPile", "Node3D", true, false)[0] as Node3D
		var whole: Transform3D = view.global_transform.affine_inverse() * pile.global_transform
		print("PROBE   mouth %s reach %.2f" % [whole.origin, Vector2(whole.origin.x, whole.origin.z).length()])
		for stone: Node in pile.get_children():
			var local: Vector3 = (stone as Node3D).position
			var box: AABB = (stone as MeshInstance3D).global_transform * (stone as MeshInstance3D).mesh.get_aabb()
			print("PROBE   stone across %.2f back %.2f up %.2f box %s" % [local.x, -local.z, local.y, box.size])
		for hand: float in [-1.0, 1.0]:
			for spot: Vector3 in WayRubbleLook.pile_spots(view, map, field, whole, side, clear.x, hand):
				print("PROBE   spot across %.2f back %.2f depth %.2f" % [spot.x, spot.y, spot.z])
