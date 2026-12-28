extends SceneTree

# What stands in a room (worker borders6, 2026-10-18, review E14, E17, E18, E20, E21): for each room named by --room=ID
# (repeatable), the window is drawn round it and every mesh of that room's view is listed -- its path under the view, its mesh,
# its centre and box (room frame), its footing (Placement META) and the ground at() under its centre, its border metas --,
# with --grep=TEXT keeping only lines holding TEXT. Headless, writes nothing.
#
# --window lists every room view the window draws round each room named, not that room's alone.
#
#   ./run.sh --headless --script tools/room_nodes_probe.gd -- --map=/path/to/adra.xml --room=8077 [--grep=wall] [--all] [--window]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var app: MapExplorer
## --floating: every instance of the room's multimeshes (the dressing: trees, webs, scatter) whose foot stands FLOAT over the land
## under it, or under it by as much.
var floating: bool = false
const FLOAT: float = 0.4

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var rooms: Array[String] = []
	var pattern: String = ""
	var every: bool = false
	var window: bool = false
	var roofs: bool = false
	for from_command_line: String in HeadlessWorld.values("room"):
		rooms.append(from_command_line)
	pattern = HeadlessWorld.argument("grep", pattern)
	every = every or HeadlessWorld.flag("all")
	window = window or HeadlessWorld.flag("window")
	roofs = roofs or HeadlessWorld.flag("roofs")
	floating = floating or HeadlessWorld.flag("floating")
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty() or rooms.is_empty():
		push_error("room_nodes_probe: --map= and --room= are needed")
		quit(2)
		return
	app = HeadlessWorld.open_world(self, "room_nodes_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:" + rooms[0]
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	for room: String in rooms:
		app.navigator.request_room(room, true)
		await HeadlessWorld.drawn_frames(self, app.window, 3000)
		for frame: int in range(6):
			await process_frame
		var listed: Array[String] = [room]
		if window:
			listed.assign(app.window.views.keys())
		for id: String in listed:
			list_view(id, pattern, every)
		if roofs:
			list_roofs()
	quit(0)

## The window's lids: their rooms, covering, a house model's name and its extent and height over its rooms' floor (--roofs).
func list_roofs() -> void:
	for key: Variant in app.window.roofing.roofs:
		var lid: MapRoof = app.window.roofing.roofs[key] as MapRoof
		if lid == null or not is_instance_valid(lid):
			continue
		var box := AABB()
		for piece: MeshInstance3D in lid.pieces:
			if piece.mesh == null:
				continue
			var part: AABB = (app.window.global_transform.affine_inverse() * piece.global_transform) * piece.mesh.get_aabb()
			box = part if box.size == Vector3.ZERO else box.merge(part)
		print("lid %s rooms %s covering %s model %s size %s base y %.2f" % [key, lid.rooms, lid.covering, lid.get_meta("turf_model", ""),
			box.size.snappedf(0.01), box.position.y])

func list_view(room: String, pattern: String, every: bool) -> void:
	var view: MapRoomView = app.window.views.get(room) as MapRoomView
	if view == null or not is_instance_valid(view):
		print("%s: no view" % room)
		return
	var lines: Array[String] = []
	var ground: Callable = Placement.view_ground(view)
	for node: Node in view.find_children("*", "Node3D", true, false):
		var shown: Node3D = node as Node3D
		if not every and not shown is MeshInstance3D and not shown.has_meta(Placement.META):
			continue
		if not shown.is_visible_in_tree():
			continue
		var line: String = describe(view, shown, ground)
		if pattern.is_empty() or line.containsn(pattern):
			lines.append(line)
	var cell: Vector3i = app.catalogue.layout.cell_of(room)
	print("== %s %s terrain %s, surfaced %s, sides %s: %d; at %s in the window, cell %s %s, frame %s" % [room,
		app.catalogue.room_table.name_of(room), view.terrain, view.surfaced, view.boundary_styles, lines.size(),
		app.window.to_local(view.global_position).snappedf(0.01), cell, app.catalogue.layout.rect_of(room), app.catalogue.layout.frame_of(room)])
	if floating:
		list_floating(view, ground)
	for side: int in range(4):
		print("  side %d: beside %s, boundary %s" % [side, app.catalogue.layout.beside(room, side),
			MapPresentation.boundary(app.catalogue, app.overlay, room, side)])
	for line: String in lines:
		print(line)

func describe(view: MapRoomView, node: Node3D, ground: Callable) -> String:
	var local: Vector3 = view.to_local(node.global_position)
	var mesh_name: String = ""
	var box := AABB()
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var mesh: Mesh = (node as MeshInstance3D).mesh
		mesh_name = mesh.resource_path.get_file() if not mesh.resource_path.is_empty() else mesh.resource_name
		box = (view.global_transform.affine_inverse() * node.global_transform) * mesh.get_aabb()
	var placed: String = ""
	var holder: Node = node
	while holder != null and holder != view:
		if holder.has_meta(Placement.META):
			var meta: Dictionary = holder.get_meta(Placement.META)
			placed = "%s%s" % [Placement.NAMES[int(meta.get("footing", 0))], "" if holder == node else "(of %s)" % holder.name]
			break
		holder = holder.get_parent()
	var under: float = float(ground.call(Vector3(local.x, 0.0, local.z))) if ground.is_valid() else NAN
	var metas: Array[String] = []
	for key: StringName in node.get_meta_list():
		if str(key).begins_with("border") or str(key) in ["door", "door_side", "kind", "model"]:
			metas.append("%s=%s" % [key, node.get_meta(key)])
	var parent: Node3D = node.get_parent() as Node3D
	var parent_at: Vector3 = view.to_local(parent.global_position) if parent != null else Vector3.ZERO
	var parent_turn: float = rad_to_deg((view.global_transform.basis.inverse() * parent.global_transform.basis).get_euler().y) if parent != null else 0.0
	var turn: float = rad_to_deg((view.global_transform.basis.inverse() * node.global_transform.basis).get_euler().y)
	return "  %s [%s] at %s turn %.0f box y %.2f..%.2f size %s ground %.2f %s %s (parent at %s turn %.0f)" % [view.get_path_to(node), mesh_name,
		local.snappedf(0.01), turn, box.position.y, box.end.y, box.size.snappedf(0.01), under, placed, " ".join(metas), parent_at.snappedf(0.01),
		parent_turn]

## The instances of the view's multimeshes whose foot stands off the land (--floating), and the room's own relief
## (DrawnGround.in_room()) against the land at nine points. (Headless, a multimesh's poses read back as IDENTITY.)
func list_floating(view: MapRoomView, ground: Callable) -> void:
	var gaps: Array[String] = []
	for x: float in [-5.0, 0.0, 5.0]:
		for z: float in [-5.0, 0.0, 5.0]:
			var at := Vector3(x, 0.0, z)
			gaps.append("%+.2f" % (DrawnGround.in_room(view, at) - float(ground.call(at))))
	print("  relief - land at 9 points: %s" % " ".join(gaps))
	for node: Node in view.find_children("*", "MultiMeshInstance3D", true, false):
		var batch := node as MultiMeshInstance3D
		if batch.multimesh == null or batch.multimesh.mesh == null or not batch.is_visible_in_tree():
			continue
		var to_view: Transform3D = view.global_transform.affine_inverse() * batch.global_transform
		var box: AABB = batch.multimesh.mesh.get_aabb()
		var count: int = batch.multimesh.visible_instance_count if batch.multimesh.visible_instance_count >= 0 else batch.multimesh.instance_count
		var poses: Array = BatchPoses.of(batch)
		var off_count: int = 0
		for i: int in range(count):
			var pose: Transform3D = poses[i] if i < poses.size() else batch.multimesh.get_instance_transform(i)
			var at: AABB = (to_view * pose) * box
			if str(batch.name) == "Terrain_webs":
				print("  web #%d: %s, %s over the land %.2f; trunks near: %s" % [i, at.get_center().snappedf(0.01), at.size.snappedf(0.01),
					float(ground.call(at.get_center())), trunks_near(view, at.get_center())])
			var under: float = float(ground.call(Vector3(at.get_center().x, 0.0, at.get_center().z)))
			if absf(at.position.y - under) > FLOAT:
				off_count += 1
				if off_count <= 12:
					print("  float %s #%d: foot %.2f over the land %.2f (%+.2f), box %s at %s" % [view.get_path_to(batch), i, at.position.y, under,
						at.position.y - under, at.size.snappedf(0.01), at.get_center().snappedf(0.01)])
		print("  multimesh %s: %d of %d off the land by > %.1f" % [view.get_path_to(batch), off_count, count, FLOAT])

## The trees of the view's dressing within 2.2 of `at` (xz), by kind and distance.
func trunks_near(view: MapRoomView, at: Vector3) -> String:
	var found: Array[String] = []
	for node: Node in view.find_children("Terrain_*", "MultiMeshInstance3D", true, false):
		var kind: String = str(node.name).trim_prefix("Terrain_")
		if not (kind.begins_with("tree_") or NatureKit.is_kit_tree(kind)) or kind.begins_with("tree_crown"):
			continue
		for pose: Variant in BatchPoses.of(node):
			var origin: Vector3 = (pose as Transform3D).origin
			var d: float = Vector2(origin.x - at.x, origin.z - at.z).length()
			if d < 2.2:
				found.append("%s %.2f (y %.2f)" % [kind, d, origin.y])
	return ", ".join(found)
