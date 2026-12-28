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
			for pile: Node in piles:
				stones += pile.get_child_count()
			var shown: bool = room == "111069" and direction == "north"
			if stones == 0 or shown:
				tell(view, map, shell, room, direction, "%s %s (%s) stones %d piles %d" % [room, direction, kind, stones, piles.size()], shown)
			view.free()
	policy.configure(map, {}, false)
	check(true, "probe ran")
	end_test(0)

func tell(view: MapRoomView, map: MapCatalogue, shell: TileStore, room: String, direction: String, named: String, shown: bool) -> void:
	var field: CaveRoomField = CaveRoomField.of(view)
	var side: int = Grid.SIDES.find(direction)
	var clear: Vector3 = shell.door_clear(room, direction)
	print("PROBE %s clear %s exits %s field %s" % [named, clear, map.exits_of(room).keys(), field != null])
	for way: WayObject in WayObject.of_view(view):
		if way.direction() != direction:
			continue
		var node := way.get_node_or_null(WayObject.LEAF_NODE) as Node3D
		if node == null:
			print("PROBE   no leaf node")
			continue
		if shown:
			way.still_leaves()
			for leaf: MeshInstance3D in WayObject.hung_leaves(way):
				WayLid.turn_leaf(view, 0.0, leaf)
			for found: Node in way.find_children("*", "MeshInstance3D", true, false):
				var mesh := found as MeshInstance3D
				if mesh.mesh != null and mesh.is_visible_in_tree():
					print("PROBE   shut %s under %s box %s" % [mesh.name, mesh.get_parent().name, mesh.global_transform * mesh.mesh.get_aabb()])
		if field == null:
			continue
		var turn := Transform3D.IDENTITY
		var holder: Node3D = node
		for pile: Node in way.find_children("DoorPile*", "Node3D", true, false):
			holder = pile.get_parent() as Node3D
			turn = (pile as Node3D).transform
		if holder == node:
			var side_dir: Vector3 = Vector3(Grid.OFFSETS[side].x, 0.0, -Grid.OFFSETS[side].y)
			print("PROBE   no pile; side direction %s node %s" % [side_dir, node.global_transform])
			continue
		var whole: Transform3D = view.global_transform.affine_inverse() * holder.global_transform * turn
		var reach: float = Vector2(whole.origin.x, whole.origin.z).length()
		var deepest: float = maxf(reach * WayRubbleLook.PILE_DEEPEST, WayRubbleLook.PILE_BACK)
		print("PROBE   mouth %s out %s reach %.2f deepest %.2f half %.2f" % [whole.origin, whole.basis.z, reach, deepest, clear.x])
		for hand: float in [-1.0, 1.0]:
			var back: float = WayRubbleLook.PILE_BACK
			while back <= deepest:
				var start: Vector3 = whole * Vector3(0.0, 0.0, -back)
				var least: float = WayRubbleLook.PILE_LEAST * 0.6
				var want: float = maxf(clear.x + WayRubbleLook.PILE_OUT - least, WayRubbleLook.LANE + least)
				var wall: Vector3 = field.against_wall(start, (whole.basis * Vector3(hand, 0.0, 0.0)).normalized(), least, want)
				var got: float = absf((whole.affine_inverse() * wall).x) if wall != Vector3.INF else -1.0
				var why: String = "takes" if got >= WayRubbleLook.LANE + least else ("wall INF" if got < 0.0 else "inside lane")
				print("PROBE   hand %d back %.2f lane depth %.2f wall at %.2f need %.2f: %s" %
						[int(hand), back, field.depth_at(start.x, start.z), got, WayRubbleLook.LANE + least, why])
				back += WayRubbleLook.PILE_STEP
		var along: float = 0.0
		while along <= reach + 1.0:
			var free: PackedFloat32Array = PackedFloat32Array()
			for hand: float in [-1.0, 1.0]:
				var x: float = 0.0
				while x < 14.0:
					var at: Vector3 = whole * Vector3(hand * x, 0.0, -along)
					if field.depth_at(at.x, at.z) < 0.0:
						break
					x += 0.2
				free.append(x)
			var middle: Vector3 = whole * Vector3(0.0, 0.0, -along)
			print("PROBE   along %.1f free left %.1f right %.1f floor %.2f" % [along, free[0], free[1], field.floor_at(middle.x, middle.z)])
			along += 0.5
