extends SceneTree

# What the window shows, mesh by mesh (ARCH.15, FEAT.132): for each room named by --room=ID (repeatable), the window is drawn
# round it from scratch and every VISIBLE mesh of its rooms and of its edge layer is written as one line: the room, the part of
# the room it stands in (a side's wall shell, what a side put on the ground, an edge of the EdgeLayer, the rest of the room), its
# mesh, its place in the window and its material. Two runs, on two commits, are compared with `diff` (or --compare=A,B): a change
# that only stops building what is never shown leaves the files equal. It also says how many nodes the window's rooms and edges
# hold and how long the window took to draw.
#
#   ./run.sh --headless --script tools/visible_edges_probe.gd -- --map=$(tools/store_paths.py map) --room=1619 --room=14967 \
#       --room=104736 --room=117094 --out=/path/to/visible.json
#   ./run.sh --headless --script tools/visible_edges_probe.gd -- --compare=/path/a.json,/path/b.json
#
# --instances: a MultiMesh written as one line an instance, its place in the window, not one line a batch: a piece laid by the
# other room of its edge, or moved from a side's copy into the edge layer (FEAT.132), is then the same line whatever batch holds it
# (compare with tools' cmp ignoring the first column, the holder).
#
# --walk=ROOM:STEPS (repeatable): the window drawn round ROOM as above, then the body walks, PACE frames a step (--pace=8, a run:
# no step waits for the window), to the first room STEPS steps away (by the map's ways, in a fixed order) and back, and the window
# is written once settled, as "walk ROOM:STEPS": what a walk leaves, the rooms that came and went and the sides whose owner changed
# on the way (MapWindow.update_owners()), compared as a room is.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var app: MapExplorer
var instances: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var rooms: Array[String] = []
	var out: String = ""
	var compare: String = ""
	var walks: Array[String] = []
	var pace: int = 8
	for from_command_line: String in HeadlessWorld.values("room"):
		rooms.append(from_command_line)
	for from_command_line: String in HeadlessWorld.values("walk"):
		walks.append(from_command_line)
	pace = int(HeadlessWorld.argument("pace", str(pace)))
	out = HeadlessWorld.argument("out", out)
	instances = instances or HeadlessWorld.flag("instances")
	compare = HeadlessWorld.argument("compare", compare)
	if not compare.is_empty():
		quit(compare_files(compare.get_slice(",", 0), compare.get_slice(",", 1)))
		return
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty() or (rooms.is_empty() and walks.is_empty()):
		push_error("visible_edges_probe: --map= and --room= or --walk= are needed")
		quit(2)
		return
	app = HeadlessWorld.open_world(self, "visible_edges_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:" + (rooms[0] if not rooms.is_empty() else walks[0].get_slice(":", 0))
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	DiscoveryPolicy.of(app.catalogue).configure(app.catalogue, {}, false)
	var report: Dictionary = {}
	for room: String in rooms:
		if not app.catalogue.rooms.has(room):
			print("%s: not on the map" % room)
			continue
		var drawn_ms: float = await draw_round(room)
		write_entry(report, room, drawn_ms)
	for walk: String in walks:
		var start: String = walk.get_slice(":", 0)
		if not app.catalogue.rooms.has(start):
			print("%s: not on the map" % start)
			continue
		await draw_round(start)
		var path: Array[String] = path_away(start, int(walk.get_slice(":", 1)))
		var flips: int = app.window.owner_flips_shown
		var rebuilt: int = int(app.window.get("rebuilt_for_sides")) if app.window.get("rebuilt_for_sides") != null else 0
		var started: int = Time.get_ticks_usec()
		var there_and_back: Array[String] = path.duplicate()
		path.reverse()
		there_and_back.append_array(path.slice(1))
		for id: String in there_and_back:
			app.navigator.request_room(id)
			for frame: int in range(pace):
				await process_frame
		await HeadlessWorld.drawn_frames(self, app.window, 5000)
		var walked_ms: float = (Time.get_ticks_usec() - started) / 1000.0
		app.window.settle_now()
		for frame: int in range(10):
			await process_frame
		var rebuilt_now: int = int(app.window.get("rebuilt_for_sides")) if app.window.get("rebuilt_for_sides") != null else 0
		print("walk %s: %d steps to %s and back, %d sides turned to shown, %d rooms built again for them" % [walk, there_and_back.size() - 1,
			path[0] if not path.is_empty() else start, app.window.owner_flips_shown - flips, rebuilt_now - rebuilt])
		write_entry(report, "walk " + walk, walked_ms)
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "\t"))
	quit(0)

## Draws the window round `room` from scratch and lets it settle: how long until it was drawn whole, in ms.
func draw_round(room: String) -> float:
	app.navigator.confirm_room(room, true)
	var started: int = Time.get_ticks_usec()
	app.window.reload_visuals(true)
	await HeadlessWorld.drawn_frames(self, app.window, 5000)
	var drawn_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	app.window.settle_now()
	for frame: int in range(10):
		await process_frame
	return drawn_ms

## What the window shows now, under `key` of the report, and its line printed.
func write_entry(report: Dictionary, key: String, drawn_ms: float) -> void:
	var lines: PackedStringArray = shown_lines()
	var nodes: int = count_nodes()
	var edges: int = shared_sides()
	var hidden: int = hidden_side_nodes()
	report[key] = {"lines": lines, "nodes": nodes, "hidden_side_nodes": hidden, "drawn_ms": drawn_ms, "views": app.window.views.size(),
		"shared_sides": edges}
	print("%s: %d rooms, %d sides with a room across, %d visible meshes, %d nodes (%d in hidden sides), drawn in %.0f ms" % [key,
		app.window.views.size(), edges, lines.size(), nodes, hidden, drawn_ms])

## The rooms walked from `start` to the first room `steps` steps away by the map's ways (the sides', then up and down, in that order;
## no deathtrap), `start` first; the farthest reached where none is that far.
func path_away(start: String, steps: int) -> Array[String]:
	var catalogue: MapCatalogue = app.catalogue
	var came_from: Dictionary[String, String] = {start: ""}
	var frontier: Array[String] = [start]
	var last: String = start
	for depth: int in range(steps):
		var next: Array[String] = []
		for here: String in frontier:
			for direction: String in Grid.SIDES + ["up", "down"]:
				for target: String in ExitRule.of_room(catalogue.rooms, here, direction):
					if came_from.has(target) or not catalogue.drawn(target) or MapPresentation.is_deathtrap(catalogue, target):
						continue
					came_from[target] = here
					next.append(target)
		if next.is_empty():
			break
		frontier = next
		last = next[0]
	var path: Array[String] = []
	var at: String = last
	while not at.is_empty():
		path.push_front(at)
		at = came_from[at]
	return path

## Every visible mesh of the window's rooms and edges, one sorted line each.
func shown_lines() -> PackedStringArray:
	var window: MapWindow = app.window
	var lines: PackedStringArray = []
	# Every child of the window: its rooms by id, its edge layer, and the rest (lids, spaces, the distant map) by name.
	var holders: Array = []
	for child: Node in window.get_children():
		if child is MapRoomView:
			holders.append([child, (child as MapRoomView).id])
		elif child == window.edges:
			holders.append([child, "edges"])
		elif child is Node3D:
			holders.append([child, stable_name(child)])
	for holder: Array in holders:
		var top: Node3D = holder[0]
		if not top.is_visible_in_tree():
			continue
		for node: Node in top.find_children("*", "GeometryInstance3D", true, false):
			var shown := node as GeometryInstance3D
			if shown == null or not shown.is_visible_in_tree():
				continue
			if not (shown is MeshInstance3D or shown is MultiMeshInstance3D):
				continue
			var at: Transform3D = window.global_transform.affine_inverse() * shown.global_transform
			if instances and shown is MultiMeshInstance3D and (shown as MultiMeshInstance3D).multimesh != null:
				var multi: MultiMesh = (shown as MultiMeshInstance3D).multimesh
				# (headless, a MultiMesh's transforms read back as they were not set: the batch's "placements" are its instances)
				var poses: Array = BatchPoses.of(shown)
				if poses.is_empty():
					var count: int = multi.visible_instance_count if multi.visible_instance_count >= 0 else multi.instance_count
					for k: int in range(count):
						poses.append(multi.get_instance_transform(k))
				for pose: Variant in poses:
					if pose is Transform3D:
						lines.append("%s %s | instance of %s | %s | %s" % [holder[1], part_of(top, shown), mesh_sig(multi.mesh),
							placed(at * (pose as Transform3D)), material_of(shown)])
				continue
			lines.append("%s %s | %s | %s | %s" % [holder[1], part_of(top, shown), mesh_of(shown), placed(at), material_of(shown)])
		if top is MapRoomView:
			for batch: DrawnBatch in (top as MapRoomView).dressing.batches:
				var world: Transform3D = window.global_transform.affine_inverse() * top.global_transform
				for pose: Transform3D in batch.poses():
					lines.append("%s room | instance of %s | %s | %s" % [holder[1], mesh_sig(batch.mesh), placed(world * pose), batch.label])
	lines.sort()
	return lines

## Where under its room a mesh stands: a side's shell, a side's ground holder, an edge node, or the room.
func part_of(top: Node3D, node: Node) -> String:
	var view := top as MapRoomView
	if view == null:
		var up: Node = node
		while up != null and up.get_parent() != top:
			up = up.get_parent()
		return "under " + (stable_name(up) if up != null else "?")
	var up: Node = node
	while up != null and up != view:
		for side: int in range(view.wall_shells.size()):
			if up == view.wall_shells[side]:
				return "side %d" % side
		for side: int in range(view.ground_sides.size()):
			if up == view.ground_sides[side]:
				return "ground side %d" % side
		up = up.get_parent()
	return "room"

## A node's name, but not one Godot made up for it (they hold a counter that differs from run to run): its class.
func stable_name(node: Node) -> String:
	var name_: String = str(node.name)
	return node.get_class() if name_.begins_with("@") or name_.contains("@") else name_

func mesh_of(node: GeometryInstance3D) -> String:
	if node is MultiMeshInstance3D:
		var multi: MultiMesh = (node as MultiMeshInstance3D).multimesh
		if multi == null:
			return "multimesh none"
		var count: int = multi.visible_instance_count if multi.visible_instance_count >= 0 else multi.instance_count
		var sum := Vector3.ZERO
		for k: int in range(count):
			sum += multi.get_instance_transform(k).origin
		return "multimesh %d of %s at %s" % [count, mesh_sig(multi.mesh), sum.snappedf(0.01)]
	return mesh_sig((node as MeshInstance3D).mesh)

func mesh_sig(mesh: Mesh) -> String:
	if mesh == null:
		return "none"
	if not mesh.resource_path.is_empty():
		return mesh.resource_path
	var vertices: int = 0
	if mesh is ArrayMesh:
		for surface: int in range(mesh.get_surface_count()):
			vertices += (mesh as ArrayMesh).surface_get_array_len(surface)
	var box: AABB = mesh.get_aabb()
	return "%s s%d v%d %s %s" % [mesh.get_class(), mesh.get_surface_count(), vertices, box.position.snappedf(0.01), box.size.snappedf(0.01)]

func placed(t: Transform3D) -> String:
	return "%s %s %s %s" % [t.origin.snappedf(0.001), t.basis.x.snappedf(0.001), t.basis.y.snappedf(0.001), t.basis.z.snappedf(0.001)]

func material_of(node: GeometryInstance3D) -> String:
	var found: Material = node.material_override
	if found == null and node is MeshInstance3D and (node as MeshInstance3D).mesh != null and (node as MeshInstance3D).mesh.get_surface_count() > 0:
		found = (node as MeshInstance3D).get_active_material(0)
	if found == null:
		return "none"
	if not found.resource_path.is_empty():
		return found.resource_path
	if found is ShaderMaterial:
		var shader: Shader = (found as ShaderMaterial).shader
		return "shader " + (shader.resource_path if shader != null else "none")
	if found is StandardMaterial3D:
		return "standard %s" % (found as StandardMaterial3D).albedo_color.to_html()
	return found.get_class()

## Nodes under the window's rooms and its edge layer.
func count_nodes() -> int:
	var total: int = 0
	for view: MapRoomView in app.window.views.values():
		total += 1 + view.find_children("*", "", true, false).size()
	if app.window.edges != null:
		total += app.window.edges.find_children("*", "", true, false).size()
	return total

## Nodes under the window's rooms' hidden side shells and what those sides put on the ground (the copies nobody sees).
func hidden_side_nodes() -> int:
	var total: int = 0
	for view: MapRoomView in app.window.views.values():
		for side: int in range(view.wall_shells.size()):
			var shell: Node3D = view.wall_shells[side]
			if not shell.visible:
				total += shell.find_children("*", "", true, false).size()
				if side < view.wall_groups.size():
					var twin: Node3D = view.ground_twins.get(view.wall_groups[side].get_instance_id())
					if twin != null and is_instance_valid(twin) and not twin.visible:
						total += 1 + twin.find_children("*", "", true, false).size()
	return total

## Sides of the window's rooms with a room across that the window draws (the edges the comparison covers).
func shared_sides() -> int:
	var count: int = 0
	for id: String in app.window.views:
		for side: int in range(4):
			if app.catalogue.layout.beside(id, side).any(func(c: String) -> bool: return app.window.views.has(c)):
				count += 1
	return count

## The lines of two reports compared room by room: 0 where they are the same, 1 where not (the first differences printed).
func compare_files(a_path: String, b_path: String) -> int:
	var a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a_path))
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(b_path))
	var differ: int = 0
	for room: String in a:
		if not b.has(room):
			print("%s: only in %s" % [room, a_path])
			differ += 1
			continue
		var left: Dictionary = {}
		for line: String in a[room]["lines"]:
			left[line] = int(left.get(line, 0)) + 1
		var right: Dictionary = {}
		for line: String in b[room]["lines"]:
			right[line] = int(right.get(line, 0)) + 1
		var only: Array[String] = []
		for line: String in left:
			if int(right.get(line, 0)) != int(left[line]):
				only.append("- " + line)
		for line: String in right:
			if int(left.get(line, 0)) != int(right[line]):
				only.append("+ " + line)
		differ += only.size()
		print("%s: %d sides with a room across, %d vs %d visible meshes, %d differ; nodes %d -> %d; drawn %.0f -> %.0f ms" % [room,
			int(a[room]["shared_sides"]), (a[room]["lines"] as Array).size(), (b[room]["lines"] as Array).size(), only.size(),
			int(a[room]["nodes"]), int(b[room]["nodes"]), float(a[room]["drawn_ms"]), float(b[room]["drawn_ms"])])
		for line: String in only.slice(0, 12):
			print("  " + line)
	return 0 if differ == 0 else 1
