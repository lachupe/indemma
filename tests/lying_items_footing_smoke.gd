# tier: fast
extends "res://tests/test_support.gd"

const ContainerView = preload("res://src/runtime/features/container_view.gd")
const CHEST_LINE: String = "A wooden chest stands here."
const GAP: float = 0.002

var failed: bool = false

func run() -> void:
	var window := MapWindow.new()
	var room := MapRoomView.new()
	room.id = "room"
	room.position = Vector3(30.0, 12.0, -20.0)
	root.add_child(room)
	window.views[room.id] = room
	var ground := Node3D.new()
	ground.name = "Ground"
	room.add_child(ground)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "TerrainSurface"
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * Grid.SIZE
	floor_mesh.mesh = plane
	floor_mesh.position = Vector3.DOWN * 0.7
	ground.add_child(floor_mesh)
	room.floor_laid = true
	room.floor_transform = Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.7)

	var props := Node3D.new()
	props.name = "Props"
	room.add_child(props)
	var chest := Node3D.new()
	chest.position = Vector3(0.0, -0.7, 4.0)
	chest.set_meta("evidence", CHEST_LINE)
	props.add_child(chest)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.position = Vector3.UP * 1.25
	chest.add_child(box)
	var original: Transform3D = chest.transform

	var ctx := Contexts.new()
	ctx.map.bind_ports(func() -> MapCatalogue: return null, func() -> MapOverlay: return null,
		func() -> MapWindow: return window)
	ctx.body.bind_ports(func() -> String: return room.id, func() -> Vector3: return Vector3.FORWARD)
	var occupants := RoomOccupants.new()
	occupants.ground = GroundField.new(null, null, window.views, Callable(), window.shaped)
	root.add_child(occupants)
	ctx.session.occupants = occupants
	var items := GroundItems.new()
	ctx.session.readers.room_objects = items
	HeldNodes.own(ctx.session.readers)
	ctx.session.room_objects = items

	var heap := GroundItemsView.new()
	heap.loot = LootRows.new(ctx.session.readers.classifier())
	root.add_child(heap)
	heap.bind(items)
	heap.set_anchor(room.global_position, 1.0,
		func(at: Vector3) -> float: return occupants.ground_field().stand_y(at.x, at.z, at.y, at.y),
		occupants.ground_field().shaped_version)

	var containers := ContainerView.new()
	containers.bind_contexts(ctx)
	root.add_child(containers)
	ctx.session.readers.room_contents.on_contents({"objects": [
		{"line": "A torch lies here.", "name": "a torch", "keyword": "torch"},
		{"line": "The corpse of a rat lies here.", "container": true, "keyword": "corpse"},
		{"line": CHEST_LINE, "container": true, "keyword": "chest"},
	]})
	containers.process_frame_work(0.0)
	check(containers.shown.size() == 2, "the corpse and matched chest are drawn from the listing")
	if containers.shown.size() == 2:
		var corpse: Node3D = containers.shown[0]["node"]
		check(containers.shown[1]["node"] == chest and chest.transform.is_equal_approx(original),
			"the matched chest behind the viewer stays where the room put it")
		check_bottoms(floor_mesh, [heap.pile, corpse])
		var original_xz := Vector2(corpse.position.x, corpse.position.z)

		floor_mesh.position = Vector3.DOWN * 1.6
		room.floor_transform = Transform3D(Basis.IDENTITY, Vector3.DOWN * 1.6)
		window.shaped.shaped_changed()
		heap.process_frame_work(0.0)
		containers.process_frame_work(0.0)
		check(is_instance_valid(corpse) and containers.shown[0]["node"] == corpse,
			"a floor rebuild settles the existing corpse")
		check_bottoms(floor_mesh, [heap.pile, containers.shown[0]["node"]])
		var settled: Node3D = containers.shown[0]["node"]
		check(Vector2(settled.position.x, settled.position.z).is_equal_approx(original_xz),
			"a floor rebuild keeps the corpse's horizontal position")
		var ring: MeshInstance3D = containers.shown[0]["ring"]
		check(absf(ring.global_position.y - ContainerView.RING_LIFT - floor_mesh.global_position.y) < GAP,
			"the selection ring follows the new floor")

	containers.clear_shown()
	check(chest.transform.is_equal_approx(original), "clearing the listing returns the matched prop to its place")
	containers.free()
	heap.free()
	occupants.free()
	room.free()
	window.free()
	end_test(1 if failed else 0)

func check_bottoms(floor_mesh: MeshInstance3D, items: Array[Node3D]) -> void:
	var drawn_y: float = (floor_mesh.global_transform * floor_mesh.get_aabb()).position.y
	for item: Node3D in items:
		if item is EntityView:
			check(absf(item.global_position.y - drawn_y) < GAP, "%s lies at %.3f on the drawn floor %.3f" % [item.name, item.global_position.y, drawn_y])
			continue
		var bottom: float = INF
		for child: Node in item.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			bottom = minf(bottom, (mesh.global_transform * mesh.get_aabb()).position.y)
		check(absf(bottom - drawn_y) < GAP, "%s bottom %.3f meets the drawn floor %.3f" % [item.name, bottom, drawn_y])
