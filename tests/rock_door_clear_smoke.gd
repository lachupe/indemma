# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const WAYS: Array[Array] = [["7349", "south"], ["107235", "west"], ["107238", "east"]]
const AHEAD: float = 4.0
const ACROSS: Array[float] = [-0.35, 0.0, 0.35]
const UP: Array[float] = [0.25, 0.5, 0.75]

var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = MapSource.require()
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	await await_until(func() -> bool: return not app.loading, 600.0, "the map")
	for way: Array in WAYS:
		await look(str(way[0]), str(way[1]))
	end_test(0)

func look(room: String, direction: String) -> void:
	app.navigator.confirm_room(room, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	app.camera_controller.set_first_person(true)
	await settle(10)
	var icon: PortalIcon = null
	for node: Node in get_nodes_in_group(CaveMouth.KNOB_MOUTHS):
		var one := node as PortalIcon
		if one != null and not one.is_queued_for_deletion() and str(one.way_in().get("room", "")) == room and str(one.way_in().get("dir", "")) == direction:
			icon = one
	check(icon != null, "%s %s: its rock mouth stands" % [room, direction])
	if icon == null:
		return
	var view: MapRoomView = app.window.views.get(room, null)
	var sill: float = TypedRead.num_of(icon.get_meta(BankMouth.SILL, 0.0))
	var opening: Vector2 = icon.get_meta(MouthFrame.FRAME_OPENING, Vector2(2.0, 1.8))
	var stood: Transform3D = icon.global_transform
	var front: float = 0.0
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.name).begins_with("Opening"):
			front = (piece.transform * piece.mesh.get_aabb()).position.z
	print("rock_door_clear: %s %s: look %s, mouth at %s facing %s, sill %.2f, opening %s, dark at %.2f, room at %s, actor at %s" % [room, direction,
			icon.get_meta(CaveMouth.LOOK, ""), stood.origin, -stood.basis.z.normalized(), sill, opening, front, view.global_position, app.actor.global_position])
	var hits: Dictionary = {}
	var rays: int = 0
	var covered: int = 0
	var meshes: Array[Node] = app.find_children("*", "MeshInstance3D", true, false)
	var land: LandHeight = app.walker.land_height()
	var multi: Array[Node] = app.find_children("*", "MultiMeshInstance3D", true, false)
	for ahead: int in range(-8, 17):
		var row: Array[float] = []
		for across: float in [-0.6, 0.0, 0.6]:
			var spot: Vector3 = stood * Vector3(across * opening.x, sill, front - ahead * 0.5)
			row.append(snappedf(land.drawn_at(Vector2(spot.x, spot.z)) - spot.y, 0.01))
		print("rock_door_clear: %s %s: land over sill %.1f before the dark: %s" % [room, direction, ahead * 0.5, row])
	for node: Node in multi:
		var many := node as MultiMeshInstance3D
		if many.multimesh == null or many.multimesh.mesh == null or not many.is_visible_in_tree():
			continue
		for index: int in range(many.multimesh.instance_count if many.multimesh.visible_instance_count < 0 else many.multimesh.visible_instance_count):
			var placed: Transform3D = many.global_transform * many.multimesh.get_instance_transform(index)
			var span: AABB = placed * many.multimesh.mesh.get_aabb()
			if span.intersects(AABB(stood * Vector3(-0.5, sill + 0.3, front - 2.0), Vector3.ONE)):
				print("rock_door_clear: %s %s: scattered %s before the mouth, box %s" % [room, direction, app.get_path_to(many), span])
	for across: float in ACROSS:
		for up: float in UP:
			var from: Vector3 = stood * Vector3(across * opening.x, sill + up * opening.y, front - AHEAD)
			var to: Vector3 = stood * Vector3(across * opening.x, sill + up * opening.y, front - 0.01)
			rays += 1
			var first: Dictionary = first_hit(meshes, icon, from, to)
			for step: int in range(int(AHEAD * 10.0)):
				var point: Vector3 = to.lerp(from, step / (AHEAD * 10.0))
				if land.drawn_at(Vector2(point.x, point.z)) > point.y and (first.is_empty() or from.distance_to(point) < from.distance_to(first["at"])):
					first = {"path": "the land", "at": point}
			if not first.is_empty():
				covered += 1
				var named: String = first["path"]
				var at: Vector3 = stood.affine_inverse() * (first["at"] as Vector3)
				hits[named] = TypedRead.arr(hits, named) + [at.snapped(Vector3.ONE * 0.01)]
	for named: String in hits:
		print("rock_door_clear: %s %s: covered by %s at %s" % [room, direction, named, hits[named]])
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction:
			for state: bool in [false, true]:
				WayObject.hold_open(view, state)
				await settle(40)
				var node := way.get_node_or_null(WayObject.LEAF_NODE) as Node3D
				for child: Node in (node.find_children("*", "MeshInstance3D", true, false) if node != null else []):
					var leaf := child as MeshInstance3D
					var box: AABB = stood.affine_inverse() * leaf.global_transform * leaf.mesh.get_aabb()
					print("rock_door_clear: %s %s: %s leaf %s visible %s box %s to %s" % [room, direction, "open" if state else "shut", leaf.name,
							leaf.is_visible_in_tree(), box.position.snapped(Vector3.ONE * 0.01), box.end.snapped(Vector3.ONE * 0.01)])
	check(covered == 0, "%s %s: nothing stands before the opening: %d of %d lines to it are covered" % [room, direction, covered, rays])

func first_hit(meshes: Array[Node], icon: PortalIcon, from: Vector3, to: Vector3) -> Dictionary:
	var found: Dictionary = {}
	var near: float = INF
	for node: Node in meshes:
		if not is_instance_valid(node):
			continue
		var piece := node as MeshInstance3D
		if piece.mesh == null or not piece.is_visible_in_tree() or str(piece.name) == "PlaceMist" or icon.is_ancestor_of(piece) or in_way(piece):
			continue
		var box: AABB = piece.global_transform * piece.mesh.get_aabb()
		if not box.intersects_segment(from, to) and not box.has_point(from):
			continue
		var into: Transform3D = piece.global_transform.affine_inverse()
		var hit: Dictionary = GpuReadback.triangles(piece.mesh).intersect_segment(into * from, into * to)
		if hit.is_empty():
			continue
		var at: Vector3 = piece.global_transform * (hit["position"] as Vector3)
		if from.distance_to(at) < near:
			near = from.distance_to(at)
			found = {"path": "%s [%s]" % [app.get_path_to(piece), piece.mesh.get_class()], "at": at}
	return found

func in_way(piece: Node) -> bool:
	var node: Node = piece
	while node != null and node != app:
		if node is WayObject:
			return true
		node = node.get_parent()
	return false
