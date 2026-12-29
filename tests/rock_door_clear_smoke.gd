# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const CaveMouths = preload("res://tests/cave_mouths_smoke.gd")
const LAND_MOST: int = 16
const WAYS: Array[Array] = [["7349", "south", true], ["107235", "west", true], ["107238", "east", false]]
const AHEAD: float = 4.0
const ACROSS: Array[float] = [-0.35, 0.0, 0.35]
const UP: Array[float] = [0.25, 0.5, 0.75]
const EDGE: float = 0.2
const LIFT: float = 0.2
const LYING: float = 1.2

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
		await look(str(way[0]), str(way[1]), bool(way[2]))
	count_over_the_map()
	end_test(0)

func count_over_the_map() -> void:
	var view: MapRoomView = app.window.views.values()[0]
	var map: MapCatalogue = view.room_build.catalogue
	var overlay: MapOverlay = view.room_build.overlay
	var layout: MapLayout = map.layout
	var holder := Node3D.new()
	root.add_child(holder)
	var under_land: Array[String] = []
	var seen: int = 0
	for id: String in map.room_table.ids():
		for way: Dictionary in layout.portals_from(id):
			if str(way.get("look", "")) != "model":
				continue
			var record: Dictionary = layout.space(StringName(str(way["space"])))
			if not CaveMouths.cave_way(map, record, way) or str(CaveMouth.look_of(map, record, way)["look"]) in [CaveMouth.NONE, CaveMouth.FALLS]:
				continue
			var stood := LocalSpaceRoot.new()
			holder.add_child(stood)
			if bool(way["front"]):
				stood.configure(map, overlay, StringName(str(way["space"])), null, Vector3i.ZERO)
			else:
				stood.configure_portal(map, overlay, way, null, Vector3i.ZERO, layout.frame_of(id))
			var icon: PortalIcon = stood.icon
			if icon != null and icon.kind == "cave" and icon.has_meta(CaveMouth.LOOK) and icon.has_meta(CaveMouth.KNOB) \
					and icon.has_meta(MouthFrame.FRAME_OPENING) and layout.has_land():
				seen += 1
				if CaveMouths.buried(layout, stood, icon):
					under_land.append("%s:%s" % [id, way["dir"]])
			stood.free()
	holder.free()
	print("rock_door_clear: rock mouths with land over the lowest quarter of the opening: %d of %d: %s" % [under_land.size(), seen, under_land])
	check(seen > 0 and under_land.size() <= LAND_MOST,
			"No more rock mouths than %d have land over the lowest quarter of the opening: %d of %d" % [LAND_MOST, under_land.size(), seen])

func look(room: String, direction: String, land_clear: bool) -> void:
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
	var hits: Dictionary = {}
	var rays: int = 0
	var covered: int = 0
	var meshes: Array[Node] = app.find_children("*", "MeshInstance3D", true, false)
	var land: LandHeight = app.walker.land_height()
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
				var drawn: Array[AABB] = []
				var grown: bool = false
				for child: Node in (node.find_children("*", "MeshInstance3D", true, false) if node != null else []):
					var leaf := child as MeshInstance3D
					grown = grown or str(leaf.get_meta("made", "")) == "growth"
					if not leaf.is_visible_in_tree():
						continue
					var box: AABB = stood.affine_inverse() * leaf.global_transform * leaf.mesh.get_aabb()
					drawn.append(box)
					print("rock_door_clear: %s %s: %s leaf %s box %s to %s" % [room, direction, "open" if state else "shut", leaf.name,
							box.position.snapped(Vector3.ONE * 0.01), box.end.snapped(Vector3.ONE * 0.01)])
				if not grown:
					continue
				if state:
					for box: AABB in drawn:
						var middle: Vector3 = stood * box.get_center()
						var ground: float = (stood.affine_inverse() * Vector3(middle.x, land.drawn_at(Vector2(middle.x, middle.z)), middle.z)).y
						check(box.position.y <= ground + LIFT and box.end.y <= ground + LYING,
								"%s %s: open, the brushwood lies on the ground: from %.2f to %.2f over ground at %.2f" % [room, direction, box.position.y, box.end.y, ground])
						check(box.position.x >= opening.x * 0.5 - EDGE or box.end.x <= -opening.x * 0.5 + EDGE,
								"%s %s: open, the brushwood lies beside the mouth: %.2f to %.2f across" % [room, direction, box.position.x, box.end.x])
				else:
					var whole: AABB = drawn[0]
					for box: AABB in drawn:
						whole = whole.merge(box)
					check(whole.size.x <= opening.x + EDGE and whole.end.y <= sill + opening.y + EDGE,
							"%s %s: shut, the brushwood is of the mouth's size: %.2f wide up to %.2f in %s" % [room, direction, whole.size.x, whole.end.y - sill, opening])
	if land_clear:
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
		var solid: TriangleMesh = piece.mesh.generate_triangle_mesh()
		var hit: Dictionary = solid.intersect_segment(into * from, into * to) if solid != null else {}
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
