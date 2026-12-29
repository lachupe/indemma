extends "res://tools/lib/tool_base.gd"

const SHOWN_METAS: Array[String] = ["rooms", "faded", "over_deck", "storey_cut_y", "storey_faded", "side_faded", "crown_owns", "over_shadow", "fades_over"]
const CASES: Array[Array] = [
	[64, "11543", 0.0, 40.0], [71, "11593", 0.0, 35.0], [73, "11599", 0.0, 35.0], [74, "11598", 0.0, 25.0], [84, "11596", 0.0, 40.0],
	[97, "3856", 0.0, 45.0], [98, "3864", 0.0, 40.0], [99, "17855", 0.0, 45.0], [101, "17857", 0.0, 45.0],
]

const COLUMNS: Array[String] = ["group", "room", "place", "area", "camera", "fault", "class", "kind", "owner", "mesh", "path", "opacity", "share", "face"]
const ABOVE_WALL: float = 0.005
const BODY_HEIGHTS: Array[float] = [0.15, 0.6, 1.1, 1.65]
const BODY_ACROSS: Array[float] = [-0.25, 0.0, 0.25]
const BUILDING: Array[String] = ["wall", "crown", "roof", "tower", "side", "house"]
const KINDS: Array[Array] = [
	["tree", "nature"], ["canopy", "nature"], ["hedge", "nature"], ["bush", "nature"], ["leaf", "nature"], ["foliage", "nature"], ["tuft", "nature"],
	["grass", "nature"], ["plant", "nature"], ["terrain", "terrain"], ["ground", "terrain"], ["rockmass", "terrain"], ["rock_mass", "terrain"],
	["caveshell", "terrain"], ["cave_shell", "terrain"], ["cliff", "terrain"], ["tower", "tower"], ["crown", "crown"], ["parapet", "crown"],
	["merlon", "crown"], ["roof", "roof"], ["wall", "wall"], ["palisade", "wall"], ["rampart", "wall"], ["gate", "wall"], ["arch", "wall"],
	["barrier", "wall"], ["chamber", "wall"], ["sidekit", "side"], ["house", "house"],
]
const MIST_SHADERS: Array[String] = ["maze_mist.gdshader", "mist_edge_thin.gdshader"]
const WORDS_LEFT_OUT: Array[String] = ["secret", "hidden", "conceal"]
const MARKS: Array[String] = ["faded", "over_deck", "over_faded", "side_faded", "storey_faded"]
const PLACE_KINDS: Array[String] = ["city", "house", "tower", "instance", "miniature", "cave", "moria"]
const SEED: int = 2247

class Entry:
	var piece: GeometryInstance3D
	var mesh: Mesh
	var placed: Transform3D
	var box: AABB

class Cause:
	var rooms: Dictionary[String, bool] = {}
	var views: Dictionary[String, bool] = {}
	var share: float = 0.0
	var rows: int = 0

class Seen:
	var key: String
	var cells: PackedStringArray
	var rays: Dictionary[int, bool] = {}
	var opacity: float = 0.0

var app: MapExplorer
var lids: Dictionary[Node, String] = {}
var roofs_named: Dictionary[String, MapRoof] = {}
var standing: Dictionary[Node, bool] = {}
var tiles: Dictionary[Node, bool] = {}
var unread: Dictionary[GeometryInstance3D, bool] = {}
var shapes: Dictionary[Mesh, TriangleMesh] = {}
var causes: Dictionary[String, Cause] = {}

func run() -> void:
	var merged: PackedStringArray = _World.list("summarise")
	if not merged.is_empty():
		summarise(merged, _World.argument("out", _World.scratch().path_join("sight_summary.tsv")))
		end_test()
		return
	var path := real_map_path()
	if path.is_empty():
		return
	root.size = Vector2i(1920, 1163)
	var offline := OfflineLink.new()
	offline.attached = false
	offline.driving = false
	offline.open_state = ""
	app = _World.open_world(self, "sight_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = offline
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(path, _World.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 240.0, "map"):
		return
	if not app.navigator.free_travel():
		check(false, "Need offline free travel")
		end_test()
		return
	if _World.flag("sweep"):
		await sweep()
	else:
		await cases()
	if is_instance_valid(app):
		app.queue_free()
		await settle()
		end_test()

func cases() -> void:
	var only: PackedStringArray = _World.list("case")
	var play_size: float = app.rig.camera.size
	FrameBudget.shared().tells_long = false
	for case: Array in CASES:
		var report: int = case[0]
		var room: String = case[1]
		if not only.is_empty() and not str(report) in only:
			continue
		app.navigator.request_room(room, true)
		await settle(4)
		if not await await_until(func() -> bool: return app.window.current == room and app.window.drawn_whole(), 120, room):
			return
		var yaw: float = float(_World.argument("yaw", str(case[2])))
		var pitch: float = float(_World.argument("pitch", str(case[3])))
		var zoom: float = float(_World.argument("zoom", "1.0"))
		app.rig.yaw = -deg_to_rad(yaw)
		app.rig.pitch = deg_to_rad(pitch)
		app.rig.camera.size = play_size * zoom
		app.rig._keep_cut = true
		app.rig.follow(app.actor, true)
		app.rig.update_camera()
		await settle(90)
		await await_until(func() -> bool: return app.window.drawn_whole() and not app.window.hooks_building(), 120, room)
		await settle(30)
		look(report, room, yaw, pitch, zoom)

func samples(feet: Vector3, scale: float) -> Dictionary[String, Vector3]:
	var out: Dictionary[String, Vector3] = {
		"player": SightCone.figure(feet, scale), "player-feet": feet + Vector3.UP * 0.1, "player-head": feet + Vector3.UP * 1.7 * scale,
	}
	var reach: float = Grid.SIZE * 0.35
	for x: int in [-1, 0, 1]:
		for z: int in [-1, 0, 1]:
			if x != 0 or z != 0:
				out["floor(%d,%d)" % [x, z]] = feet + Vector3(x * reach, 0.2, z * reach)
				out["body(%d,%d)" % [x, z]] = feet + Vector3(x * reach, 1.5, z * reach)
	for z: int in [-1, 0, 1]:
		out["below(0,%d)" % z] = feet + Vector3(0.0, -3.0, z * Grid.SIZE)
	return out

func look(report: int, room: String, yaw: float, pitch: float, zoom: float) -> void:
	var camera: Camera3D = app.rig.camera
	var feet: Vector3 = app.actor.global_position
	var scale: float = app.camera_controller.view_scale()
	var eye: Vector3 = eye_of(camera)
	print("\nCASE report ", report, " room ", room, " yaw ", yaw, " pitch ", pitch, " zoom ", zoom, " feet ", feet, " eye ", eye, " scale ", scale)
	name_lids()
	var targets: Dictionary[String, Vector3] = samples(feet, scale)
	var rays: Dictionary[String, Vector3] = {}
	for name: String in targets:
		rays[name] = camera.project_ray_origin(camera.unproject_position(targets[name]))
	var found: Array[Dictionary] = []
	for node: Node in app.window.find_children("*", "GeometryInstance3D", true, false):
		var piece := node as GeometryInstance3D
		if app.actor.is_ancestor_of(piece):
			continue
		var hits: Array[String] = []
		var nearest: Dictionary[String, Variant] = {}
		for name: String in targets:
			var hit: Dictionary[String, Variant] = strike(piece, rays[name], targets[name])
			if hit.is_empty():
				continue
			hits.append(name)
			if nearest.is_empty() or (not hits[0].begins_with("player") and along_of(hit) < along_of(nearest)):
				nearest = hit
		if not hits.is_empty():
			found.append({"piece": piece, "hits": hits, "hit": nearest, "along": along_of(nearest)})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return along_of(a) < along_of(b))
	for entry: Dictionary in found:
		var piece: GeometryInstance3D = entry["piece"]
		var hits: Array[String] = entry["hits"]
		var hit: Dictionary[String, Variant] = entry["hit"]
		describe(piece, hits, hit, eye, feet, scale)
	print("CASE report ", report, " pieces ", found.size())

func along_of(hit: Dictionary) -> float:
	var along: float = hit["along"]
	return along

func name_lids() -> void:
	lids.clear()
	roofs_named.clear()
	standing.clear()
	tiles.clear()
	name_roofs(app.window.roofing.roofs)
	for space: LocalSpaceRoot in app.window.local_spaces.space_roots.values():
		standing[space] = true
		name_roofs(space.roofs)
	for view: MapRoomView in app.window.views.values():
		standing[view] = true
	for tile: Node3D in app.window.sides.built.values():
		tiles[tile] = true

func name_roofs(roofs: Dictionary[String, MapRoof]) -> void:
	for id: String in roofs:
		lids[roofs[id]] = id
		roofs_named[id] = roofs[id]
		standing[roofs[id]] = true
		for piece: Variant in roofs[id].pieces:
			if is_instance_valid(piece):
				var held: Node = piece
				lids[held] = id

func strike(piece: GeometryInstance3D, from: Vector3, to: Vector3) -> Dictionary[String, Variant]:
	if piece is MeshInstance3D:
		var single: MeshInstance3D = piece
		return strike_mesh(single.mesh, single.global_transform, from, to)
	var best: Dictionary[String, Variant] = {}
	if piece is MultiMeshInstance3D:
		var batch: MultiMesh = (piece as MultiMeshInstance3D).multimesh
		if batch == null or batch.mesh == null:
			return best
		var shown: int = batch.instance_count if batch.visible_instance_count < 0 else mini(batch.visible_instance_count, batch.instance_count)
		var poses: Array[Transform3D] = poses_of(piece as MultiMeshInstance3D)
		for index: int in mini(shown, poses.size()):
			var hit: Dictionary[String, Variant] = strike_mesh(batch.mesh, piece.global_transform * poses[index], from, to)
			if not hit.is_empty() and (best.is_empty() or along_of(hit) < along_of(best)):
				best = hit
	return best

func strike_mesh(mesh: Mesh, placed: Transform3D, from: Vector3, to: Vector3) -> Dictionary[String, Variant]:
	if mesh == null or mesh.get_surface_count() == 0 or is_zero_approx(placed.basis.determinant()):
		return {}
	var into: Transform3D = placed.affine_inverse()
	var start: Vector3 = into * from
	var end: Vector3 = into * to
	var boxed: Variant = mesh.get_aabb().intersects_segment(start, end)
	if boxed == null:
		return {}
	var shape: TriangleMesh = shape_of(mesh)
	if shape == null:
		var entered: Vector3 = boxed
		var at: Vector3 = placed * entered
		return {"at": at, "along": from.distance_to(at), "face": "box only"}
	var hit := shape.intersect_segment(start, end)
	if hit.is_empty():
		return {}
	var found_at: Vector3 = hit["position"]
	var point: Vector3 = placed * found_at
	var face: String = "unknown"
	var index: int = int(hit.get("face_index", -1))
	var faces: PackedVector3Array = shape.get_faces()
	if index >= 0 and index * 3 + 2 < faces.size():
		var plane := Plane(faces[index * 3], faces[index * 3 + 1], faces[index * 3 + 2])
		face = "front" if plane.is_point_over(start) else "back"
	return {"at": point, "along": from.distance_to(point), "face": face}

func shape_of(mesh: Mesh) -> TriangleMesh:
	if not GpuReadback.is_shown(mesh):
		return GpuReadback.triangles(mesh)
	if not shapes.has(mesh):
		shapes[mesh] = GpuReadback.measured_triangles(mesh)
	return shapes[mesh]

func describe(piece: GeometryInstance3D, hits: Array[String], hit: Dictionary, eye: Vector3, feet: Vector3, scale: float) -> void:
	var owners: Array[String] = []
	var metas: Array[String] = []
	var hidden_by: String = ""
	var node: Node = piece
	while node != null and node != app.window:
		if lids.has(node) and owners.filter(func(owner: String) -> bool: return owner.begins_with("lid ")).is_empty():
			owners.append("lid of room %s" % lids[node])
		var script: Script = node.get_script()
		if script != null and not script.get_global_name().is_empty():
			owners.append("%s<%s>" % [node.name, script.get_global_name()])
		for key: String in SHOWN_METAS:
			if node.has_meta(key):
				metas.append("%s.%s=%s" % [node.name, key, node.get_meta(key)])
		if node is Node3D and not (node as Node3D).visible:
			hidden_by = str(node.name)
		node = node.get_parent()
	var mesh: Mesh = null
	var materials: Array[Material] = []
	if piece is MeshInstance3D:
		var single: MeshInstance3D = piece
		mesh = single.mesh
		for surface: int in mesh.get_surface_count():
			materials.append(single.get_active_material(surface))
	else:
		mesh = (piece as MultiMeshInstance3D).multimesh.mesh
		for surface: int in mesh.get_surface_count():
			materials.append(piece.material_override if piece.material_override != null else mesh.surface_get_material(surface))
	var at: Vector3 = hit["at"]
	var seen: Array[String] = []
	for material: Material in materials:
		var line: String = drawn(piece, material, at, eye, feet, scale)
		if not line in seen:
			seen.append(line)
	var state: String = ""
	if hidden_by != "":
		state = "HIDDEN by %s, drawn 0" % hidden_by
	elif piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		state = "SHADOWS ONLY, drawn 0"
	elif piece.layers & app.rig.camera.cull_mask == 0:
		state = "LAYER NOT SEEN, drawn 0"
	var label: String = mesh.resource_path if not mesh.resource_path.is_empty() else "%s:%s" % [mesh.get_class(), mesh.resource_name]
	print("  ", "PLAYER " if hits[0].begins_with("player") else "       ", str(app.window.get_path_to(piece)))
	print("          owner ", " < ".join(owners), " | mesh ", label, " size ", mesh.get_aabb().size, " | hit ", at, " dist %.1f face %s" % [along_of(hit), hit["face"]])
	print("          rays ", ",".join(hits))
	print("          ", state if state != "" else " ; ".join(seen))
	if not metas.is_empty():
		print("          meta ", " ".join(metas))

func drawn(piece: GeometryInstance3D, material: Material, at: Vector3, eye: Vector3, feet: Vector3, scale: float) -> String:
	var notes: Array[String] = []
	var opacity: float = opacity_at(piece, material, at, eye, feet, scale, notes)
	return "drawn %.2f (%s)" % [opacity, ", ".join(notes)]

func opacity_at(piece: GeometryInstance3D, material: Material, at: Vector3, eye: Vector3, feet: Vector3, scale: float, notes: Array[String]) -> float:
	var opacity: float = 1.0
	if material is BaseMaterial3D:
		var base: BaseMaterial3D = material
		if base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			opacity = base.albedo_color.a
		notes.append("standard cull %d transparency %d" % [base.cull_mode, base.transparency])
	elif material is ShaderMaterial:
		var shaded: ShaderMaterial = material
		var path: String = shaded.shader.resource_path if shaded.shader != null else ""
		var value: Variant = shaded.get_shader_parameter("opacity")
		if value is float:
			opacity = value
		elif path.contains("fade"):
			opacity = Palette.FADE_OPACITY
			notes.append("opacity default")
		var code: String = shaded.shader.code if shaded.shader != null else ""
		for mode: String in ["cull_disabled", "cull_front"]:
			if code.contains(mode):
				notes.append(mode)
		notes.append(path.get_file() if not path.is_empty() else "inline shader")
		for limit: String in ["cut_y", "cut_below"]:
			var set_to: Variant = piece.get_instance_shader_parameter(limit)
			if set_to == null:
				set_to = shaded.get_shader_parameter(limit)
			if set_to is float and code_reads(path, limit):
				notes.append("%s %s" % [limit, set_to])
				var height: float = set_to
				if (limit == "cut_y" and at.y > height) or (limit == "cut_below" and at.y < height):
					opacity = 0.0
					notes.append("hit point cut away")
		var lifted: Variant = shaded.get_shader_parameter("over_head")
		if lifted is float:
			var share_left: float = lifted
			opacity *= share_left
			notes.append("over head %.2f" % share_left)
		var cleared: float = cleared_at(shaded, code, at, eye, feet, scale)
		if cleared > 0.0:
			opacity *= 1.0 - cleared
			notes.append("shader leaves out %.2f" % cleared)
	else:
		notes.append("no material" if material == null else material.get_class())
	var cutaway: Variant = piece.get_instance_shader_parameter("house_cutaway")
	if cutaway is bool and cutaway and reads_cutaway(material):
		var share: float = dither(at, eye, feet, scale)
		opacity *= share
		notes.append("house_cutaway on, pixels kept at hit %.2f" % share)
	opacity *= 1.0 - piece.transparency
	return opacity

func cleared_at(shaded: ShaderMaterial, code: String, at: Vector3, eye: Vector3, feet: Vector3, scale: float) -> float:
	var camera: Camera3D = app.rig.camera
	var figure: Vector3 = SightCone.figure(feet, scale)
	var amount: float = 0.0
	var tilt: float = asin(clampf(camera.global_basis.z.y, -1.0, 1.0))
	if code.contains("palette_opaque.gdshaderinc") or code.contains("palette_canopy_body") or code.contains("sight_cleared(") or code.contains("sight_amount("):
		amount = SightCone.Props.amount(eye, figure, SightCone.Props.radius_for(tilt, scale, false, app.rig.third), at)
	if code.contains("palette_canopy_body"):
		amount = maxf(amount, SightCone.cone_amount(eye, figure, SightCone.radius(scale, false), at, 0.6))
	if code.contains("rock_cut.gdshaderinc"):
		var focus: Variant = shaded.get_shader_parameter("cut_focus")
		var radius: Variant = shaded.get_shader_parameter("cut_radius")
		if focus is Vector3 and radius is float:
			var centre: Vector3 = focus
			var width: float = radius
			amount = maxf(amount, rock_amount(eye, centre, width, at))
	return amount

func rock_amount(eye: Vector3, focus: Vector3, radius: float, at: Vector3) -> float:
	var line: Vector3 = focus - eye
	var length: float = line.length()
	if radius <= 0.0 or length < 5.0:
		return 0.0
	var along: float = (at - eye).dot(line) / length
	if along <= 0.0 or along >= length:
		return 0.0
	var reach: float = radius * (0.2 + 0.8 * along / length)
	return 1.0 - smoothstep(0.72 * reach, reach, at.distance_to(eye + line * (along / length)))

func eye_of(camera: Camera3D) -> Vector3:
	return camera.global_position + camera.global_basis.x * camera.h_offset + camera.global_basis.y * camera.v_offset

func poses_of(node: MultiMeshInstance3D) -> Array[Transform3D]:
	var batch: MultiMesh = node.multimesh
	var out: Array[Transform3D] = []
	if BatchPoses.has(node):
		for pose: Transform3D in BatchPoses.of(node):
			out.append(pose)
		if out.size() >= batch.instance_count:
			return out
		out.clear()
	var stride: int = 12 + (4 if batch.use_colors else 0) + (4 if batch.use_custom_data else 0)
	var rows: PackedFloat32Array = batch.buffer
	if batch.transform_format == MultiMesh.TRANSFORM_3D and rows.size() >= stride * batch.instance_count and batch.instance_count > 0:
		for index: int in batch.instance_count:
			out.append(BatchPoses.from_rows(rows, index * stride))
		return out
	for index: int in batch.instance_count:
		out.append(batch.get_instance_transform(index))
	if batch.instance_count > 1 and out[0] == Transform3D.IDENTITY and out[batch.instance_count - 1] == Transform3D.IDENTITY:
		unread[node] = true
	return out

func reads_cutaway(material: Material) -> bool:
	if not material is ShaderMaterial:
		return false
	var shader: Shader = (material as ShaderMaterial).shader
	return shader != null and (shader.resource_path.contains("house") or shader.resource_path.contains("window_glow"))

func code_reads(path: String, limit: String) -> bool:
	return path.contains("house") or (limit == "cut_y" and path.contains("cut"))

func dither(point: Vector3, eye: Vector3, feet: Vector3, scale: float) -> float:
	var width: float = SightCone.radius(scale, false)
	var figure: Vector3 = SightCone.figure(feet, scale)
	var ray: Vector3 = figure - eye
	var offset: Vector3 = point - eye
	var along: float = offset.dot(ray) / maxf(ray.length_squared(), 0.0001)
	var reach: float = SightCone.cone_at(eye, figure, width, point).y
	if reach <= 0.0:
		return 1.0
	var across: Vector3 = offset - ray * along
	var right: Vector3 = app.rig.camera.global_basis.x
	var sideways: float = across.dot(right)
	var up: Vector3 = across - right * sideways
	var squared: float = (sideways * sideways / (SightCone.House.WIDE * SightCone.House.WIDE) + up.length_squared() / (SightCone.House.TALL * SightCone.House.TALL)) / (reach * reach)
	if squared >= SightCone.House.SOLID_SQUARED:
		return 1.0
	return lerpf(Palette.FADE_OPACITY, 1.0, smoothstep(SightCone.House.CLEAR, SightCone.House.SOLID, sqrt(squared)))

func sweep() -> void:
	var rooms: Array[String] = chosen_rooms()
	var from: int = int(_World.argument("from", "0"))
	var minutes: float = float(_World.argument("minutes", "28"))
	var frames: int = int(_World.argument("frames", "6"))
	var out: String = _World.argument("out", _World.scratch().path_join("sight_sweep.tsv"))
	var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		check(false, "Cannot write " + out)
		return
	file.store_line("\t".join(COLUMNS))
	print("SWEEP rooms ", rooms.size(), " from ", from, " rows ", out)
	FrameBudget.shared().tells_long = false
	var files := PackedStringArray([out])
	var summary: String = out.get_basename() + ".summary.tsv"
	var began: int = Time.get_ticks_msec()
	var done: int = 0
	var index: int = from
	while index < rooms.size() and Time.get_ticks_msec() - began < int(minutes * 60000.0):
		await sweep_room(rooms[index], frames, file)
		file.flush()
		index += 1
		done += 1
		if done % 10 == 0 or index == rooms.size():
			var spent: float = (Time.get_ticks_msec() - began) / 1000.0
			print("SWEEP ", index, "/", rooms.size(), " s/room %.2f" % (spent / done), " left %.0f min" % (spent / done * (rooms.size() - index) / 60.0),
				" memory %d MB" % (OS.get_static_memory_peak_usage() / 1048576))
			summarise(files, summary, 0)
	file.close()
	summarise(files, summary, 40)
	print("SWEEP measured ", done, " rooms, not reached ", rooms.size() - index, " (continue with --from=", index, ")", " unreadable batches ", unread.size())

func group_name(id: String) -> String:
	var cave: bool = BakedRooms.flag(app.catalogue, id, "cave") or app.catalogue.field(id, "area", "") == "Moria"
	return "caves" if cave else "built"

func chosen_rooms() -> Array[String]:
	var listed: PackedStringArray = _World.list("ids")
	var out: Array[String] = []
	if not listed.is_empty():
		out.assign(listed)
		return out
	var shares: Dictionary[String, Array] = {}
	for id: String in app.catalogue.room_table.ids():
		if not app.catalogue.mapped(id) or BakedRooms.deathtrap(app.catalogue, id):
			continue
		var place: PackedStringArray = place_of(id)
		if place.is_empty():
			continue
		var key: String = "|".join(place)
		if not shares.has(key):
			shares[key] = []
		shares[key].append(("%d/%s" % [SEED, id]).md5_text() + " " + id)
	var lines: Array[Array] = []
	for kind: String in PLACE_KINDS:
		var names: Array[String] = []
		for key: String in shares:
			if key.begins_with(kind + "|"):
				names.append(key)
		names.sort_custom(func(a: String, b: String) -> bool: return ("%d/%s" % [SEED, a]).md5_text() < ("%d/%s" % [SEED, b]).md5_text())
		var queues: Array[Array] = []
		for key: String in names:
			shares[key].sort()
			queues.append(shares[key])
		lines.append(in_turn(queues))
	var sample: int = int(_World.argument("rooms", "200"))
	var slice: PackedStringArray = _World.argument("slice", "1/1").split("/")
	var part: int = int(slice[0]) - 1
	var parts: int = maxi(1, int(slice[1]) if slice.size() > 1 else 1)
	var all: Array[String] = in_turn(lines)
	for at: int in range(part, all.size(), parts):
		if sample > 0 and out.size() >= sample:
			break
		out.append(all[at].get_slice(" ", 1))
	return out

func in_turn(queues: Array[Array]) -> Array[String]:
	var out: Array[String] = []
	var depth: int = 0
	var left: bool = true
	while left:
		left = false
		for queue: Array in queues:
			if depth < queue.size():
				out.append(str(queue[depth]))
				left = true
		depth += 1
	return out

func place_of(id: String) -> PackedStringArray:
	var area: String = app.catalogue.field(id, "area", "")
	var layout: MapLayout = app.catalogue.layout
	var space: StringName = layout.space_of(id)
	var model: String = BakedRooms.word(app.catalogue, id, "house_model")
	if area == "Moria":
		return PackedStringArray(["moria", area])
	if layout.miniature_space(space):
		return PackedStringArray(["miniature", str(space)])
	if space != MapLayout.WORLD:
		return PackedStringArray(["instance", str(space)])
	if BakedRooms.flag(app.catalogue, id, "cave"):
		return PackedStringArray(["cave", area])
	if model.to_lower().contains("tower") or BakedRooms.flag(app.catalogue, id, "watch_platform") or BakedRooms.flag(app.catalogue, id, "wall_top"):
		return PackedStringArray(["tower", area])
	if not model.is_empty():
		return PackedStringArray(["house", model])
	if BakedRooms.flag(app.catalogue, id, "roofed_city"):
		return PackedStringArray(["city", area])
	return PackedStringArray()

func own_building(room: String) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {room: true}
	var own: Array[String] = [room]
	for one: String in SidePieces.taken_off_with(app.catalogue, own):
		found[one] = true
	for one: Variant in HouseKitRoofs.house_seen(app.catalogue, room):
		found[str(one)] = true
	return found

func own_lid(lid: String, home: Dictionary[String, bool]) -> bool:
	if not roofs_named.has(lid):
		return false
	return home.keys().any(func(one: String) -> bool: return roofs_named[lid].holds(one))

func put_away(node: Node) -> String:
	if node.has_meta(InsideOnly.META) or node.has_meta(InsideOnly.BLIND) or node.has_meta(InsideOnly.FACING) or node.is_in_group(InsideOnly.LEAVES):
		return "inside only"
	if TypedRead.flag_of(node.get_meta(SideKitDraw.MASKED_META, false)):
		return "masked"
	if node.get_instance_id() == app.window.wall_fade._uncovered:
		return "cover off"
	if tiles.has(node) or ((node is MapRoomView or node is MapRoof or node is LocalSpaceRoot) and not standing.has(node)):
		return "put away"
	return ""

func sweep_room(room: String, frames: int, file: FileAccess) -> void:
	var asked: bool = app.navigator.request_room(room, true)
	await settle(4)
	var ready: Callable = func() -> bool: return app.window.current == room and app.window.drawn_whole() and not app.window.hooks_building()
	var drawn: Callable = func() -> bool: return app.window.current == room and app.window.drawn_whole()
	var whole: bool = asked and await await_frames_until(ready, 30.0)
	if asked and not whole and await await_frames_until(drawn, 30.0):
		ready = drawn
	elif asked and not whole and app.window.current == room:
		ready = func() -> bool: return app.window.current == room
		print("SWEEP room ", room, " measured not drawn whole, hooks building ", app.window.hooks_building())
	elif not whole:
		file.store_line("\t".join([group_name(room), room, "", "", "", "SKIPPED", "not drawn", "", "", "", "", "", "", ""]))
		return
	var home: Dictionary[String, bool] = own_building(room)
	var entries: Array[Entry] = []
	var nodes: int = 0
	for third: bool in [false, true]:
		if third:
			app.camera_controller.third_person()
		else:
			app.camera_controller.focus_room()
		await settle(4)
		if third and app.camera_controller.under_cover():
			break
		var start: float = app.rig.yaw
		var turns: int = 4 if third else 8
		for turn: int in turns:
			app.rig.yaw = start + TAU * turn / turns
			app.rig._keep_cut = true
			app.rig.follow(app.actor, true)
			app.rig.update_camera()
			await settle(30 if turn == 0 else frames)
			await await_frames_until(ready, 10.0)
			var stale: bool = entries.any(func(entry: Entry) -> bool: return not is_instance_valid(entry.piece))
			if entries.is_empty() or stale or nodes != get_node_count():
				nodes = get_node_count()
				entries = collect(app.actor.global_position)
			var camera: String = "%s-%03d" % ["third" if third else "play", 360 * turn / turns]
			for seen: Seen in measure(entries, home):
				write_row(file, seen, room, camera)
	app.camera_controller.focus_room()

func collect(feet: Vector3) -> Array[Entry]:
	var out: Array[Entry] = []
	var near := AABB(feet - Vector3(150.0, 100.0, 150.0), Vector3(300.0, 300.0, 300.0))
	for node: Node in app.window.find_children("*", "GeometryInstance3D", true, false):
		var piece := node as GeometryInstance3D
		if app.actor.is_ancestor_of(piece):
			continue
		var mesh: Mesh = null
		var poses: Array[Transform3D] = [Transform3D.IDENTITY]
		if piece is MeshInstance3D:
			mesh = (piece as MeshInstance3D).mesh
		elif piece is MultiMeshInstance3D:
			var batch: MultiMesh = (piece as MultiMeshInstance3D).multimesh
			if batch == null or batch.mesh == null:
				continue
			mesh = batch.mesh
			poses = poses_of(piece as MultiMeshInstance3D)
			if batch.visible_instance_count >= 0:
				poses = poses.slice(0, batch.visible_instance_count)
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		for pose: Transform3D in poses:
			var entry := Entry.new()
			entry.piece = piece
			entry.mesh = mesh
			entry.placed = piece.global_transform * pose
			entry.box = entry.placed * mesh.get_aabb()
			if entry.box.intersects(near) and entry.box.get_longest_axis_size() > 0.4:
				out.append(entry)
	return out

func body_points(feet: Vector3, scale: float) -> Array[Vector3]:
	var right: Vector3 = app.rig.camera.global_basis.x
	var out: Array[Vector3] = []
	for height: float in BODY_HEIGHTS:
		for across: float in BODY_ACROSS:
			out.append(feet + Vector3.UP * height * scale + right * across * scale)
	return out

func facts_of(piece: GeometryInstance3D, mesh: Mesh) -> Dictionary[String, Variant]:
	var owners: Array[String] = []
	var words: String = ""
	var marks: Array[String] = []
	var reason: String = ""
	var lid: String = ""
	var holder_marked: bool = false
	var replaced: bool = false
	var hidden_by: String = ""
	var stowed: String = ""
	var node: Node = piece
	while node != null and node != app.window:
		if lid.is_empty() and lids.has(node):
			lid = lids[node]
		var script: Script = node.get_script()
		if script != null and not script.get_global_name().is_empty():
			owners.append(str(script.get_global_name()))
		words += " " + str(node.name)
		for mark: String in MARKS:
			if node.has_meta(mark) and TypedRead.flag_of(node.get_meta(mark)) and not mark in marks:
				marks.append(mark)
		holder_marked = holder_marked or node.has_meta("plane_normal")
		replaced = replaced or node.has_meta("crown_owns")
		if reason.is_empty() and node is Node3D and not (node as Node3D).visible:
			reason = "node hidden"
		if node is Node3D and not (node as Node3D).visible:
			var over: Script = node.get_script()
			hidden_by = "%s<%s>" % [node.name, over.get_global_name() if over != null else StringName(node.get_class())]
			if stowed.is_empty():
				stowed = put_away(node)
		node = node.get_parent()
	var materials: Array[Material] = []
	for surface: int in mesh.get_surface_count():
		var material: Material = null
		if piece is MeshInstance3D:
			material = (piece as MeshInstance3D).get_active_material(surface)
		else:
			material = piece.material_override if piece.material_override != null else mesh.surface_get_material(surface)
		if not material in materials:
			materials.append(material)
	var shader: String = ""
	var culls: Dictionary[int, bool] = {}
	for material: Material in materials:
		if material is BaseMaterial3D:
			shader = "standard"
			culls[(material as BaseMaterial3D).cull_mode] = true
		elif material is ShaderMaterial and (material as ShaderMaterial).shader != null:
			var used: Shader = (material as ShaderMaterial).shader
			shader = used.resource_path.get_file()
			culls[2 if used.code.contains("cull_disabled") else (1 if used.code.contains("cull_front") else 0)] = true
	var label: String = mesh.resource_path.get_file() if not mesh.resource_path.is_empty() else "%s:%s" % [mesh.get_class(), mesh.resource_name]
	var chain: String = "<".join(PackedStringArray(owners.slice(0, 3)))
	words = ("%s %s %s %s" % [words, chain, label, shader]).to_lower()
	var kind: String = "prop"
	for pair: Array in KINDS:
		var word: String = pair[0]
		if words.contains(word):
			kind = pair[1]
			break
	if shader in MIST_SHADERS:
		kind = "mist"
	if holder_marked and kind == "prop":
		kind = "wall"
	if not lid.is_empty() and not kind in ["crown", "tower", "mist"]:
		kind = "roof"
	if piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		reason = "deck over, shadows only" if piece.has_meta("over_shadow") else ("shadows only" if reason.is_empty() else reason)
	if reason == "node hidden" and not lid.is_empty():
		reason = "lid off"
	elif reason == "node hidden" and marks.is_empty():
		reason = "hidden, no sight mark"
	if replaced and not piece.is_visible_in_tree():
		reason = "replaced"
	var cull: int = culls.keys()[0] if culls.size() == 1 else 2
	var detail: String = ("hidden by %s" % plain(hidden_by) if not hidden_by.is_empty() else "") + (" lid of %s" % lid if not lid.is_empty() else "")
	return {"detail": detail, "owner": plain(chain if lid.is_empty() else "lid<" + chain), "mesh": plain(label), "kind": kind, "lid": lid, "reason": reason, "stowed": stowed,
		"materials": materials, "cull": cull, "path": shader + (" " + "+".join(marks) if not marks.is_empty() else " unfaded")}

func plain(text: String) -> String:
	var low: String = text.to_lower()
	for word: String in WORDS_LEFT_OUT:
		if low.contains(word):
			return "piece"
	return text.replace("\t", " ")

func measure(entries: Array[Entry], home: Dictionary[String, bool]) -> Array[Seen]:
	var camera: Camera3D = app.rig.camera
	var feet: Vector3 = app.actor.global_position
	var scale: float = app.camera_controller.view_scale()
	var eye: Vector3 = eye_of(camera)
	name_lids()
	var targets: Array[Vector3] = body_points(feet, scale)
	var origins: Array[Vector3] = []
	for target: Vector3 in targets:
		origins.append(camera.project_ray_origin(camera.unproject_position(target)))
	var middle: Vector3 = SightCone.figure(feet, scale)
	var from: Vector3 = camera.project_ray_origin(camera.unproject_position(middle))
	var margin: float = 1.5 * scale + 0.3
	var facts: Dictionary[GeometryInstance3D, Dictionary] = {}
	var found: Dictionary[String, Seen] = {}
	for entry: Entry in entries:
		if not is_instance_valid(entry.piece) or entry.piece.layers & camera.cull_mask == 0 or out_of_range(entry.piece, camera):
			continue
		var crossed: bool = entry.box.grow(margin).intersects_segment(from, middle) != null
		if not crossed and not camera.is_position_in_frustum(entry.box.get_center()):
			continue
		if not crossed and entry.piece.is_visible_in_tree() and entry.piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if not facts.has(entry.piece):
			facts[entry.piece] = facts_of(entry.piece, entry.mesh)
		var fact: Dictionary[String, Variant] = facts[entry.piece]
		var reason: String = fact["reason"]
		if reason == "replaced" or (not crossed and reason.is_empty()):
			continue
		var kind: String = fact["kind"]
		var lid: String = fact["lid"]
		var gone: Dictionary[int, bool] = {}
		if crossed:
			for ray: int in targets.size():
				var hit: Dictionary[String, Variant] = drawn_hit(entry, fact, origins[ray], targets[ray])
				if hit.is_empty():
					continue
				var at: Vector3 = hit["at"]
				var opacity: float = 0.0
				if reason.is_empty():
					var materials: Array[Material] = fact["materials"]
					for material: Material in materials:
						var notes: Array[String] = []
						var value: float = opacity_at(entry.piece, material, at, eye, feet, scale, notes)
						opacity = maxf(opacity, value)
				if opacity > Palette.FADE_OPACITY + ABOVE_WALL:
					var grade: String = "building" if kind in BUILDING else (kind if kind != "prop" else "other")
					var path: String = fact["path"]
					note(found, ["BLOCKED", grade, kind, fact["owner"], fact["mesh"], path], ray, opacity, str(hit["face"]))
				elif opacity < 0.01 and kind in BUILDING:
					gone[ray] = true
		if not kind in BUILDING or (reason.is_empty() and gone.is_empty()):
			continue
		var lost: String = reason if not reason.is_empty() else "cut or clear at the body"
		if lost == "shadows only" and gone.is_empty():
			continue
		var grade: String = "building"
		var stowed: String = fact["stowed"]
		if lost == "lid off" and own_lid(lid, home):
			grade = "lid-by-decision"
		elif not stowed.is_empty():
			grade = stowed
		elif lost == "hidden, no sight mark" and gone.is_empty():
			grade = "unmarked off line"
		elif lost == "hidden, no sight mark" or lost == "shadows only":
			grade = "unmarked"
		var path: String = "%s, %s" % [lost, "in the way" if not gone.is_empty() else "not in the way"]
		var row: PackedStringArray = ["VANISHED", grade, kind, fact["owner"], fact["mesh"], path]
		var detail: String = fact["detail"]
		note(found, row, -1, 0.0, detail)
		for ray: int in gone:
			note(found, row, ray, 0.0, detail)
	var out: Array[Seen] = []
	out.assign(found.values())
	return out

func out_of_range(piece: GeometryInstance3D, camera: Camera3D) -> bool:
	var away: float = camera.global_position.distance_to(piece.global_position)
	var near: float = piece.visibility_range_begin
	var far: float = piece.visibility_range_end
	return (near > 0.0 and away < near) or (far > 0.0 and away > far)

func drawn_hit(entry: Entry, fact: Dictionary, from: Vector3, to: Vector3) -> Dictionary[String, Variant]:
	if entry.box.intersects_segment(from, to) == null:
		return {}
	var cull: int = fact["cull"]
	var start: Vector3 = from
	for attempt: int in 3:
		var hit: Dictionary[String, Variant] = strike_mesh(entry.mesh, entry.placed, start, to)
		if hit.is_empty():
			return {}
		var face: String = hit["face"]
		if not ((cull == 0 and face == "back") or (cull == 1 and face == "front")):
			return hit
		var at: Vector3 = hit["at"]
		start = at + (to - from).normalized() * 0.02
		if start.distance_to(from) >= to.distance_to(from):
			return {}
	return {}

func note(found: Dictionary[String, Seen], cells: PackedStringArray, ray: int, opacity: float, face: String) -> void:
	var key: String = "|".join(cells)
	if not found.has(key):
		var made := Seen.new()
		made.key = key
		made.cells = cells.duplicate()
		made.cells.append(face)
		found[key] = made
	var seen: Seen = found[key]
	if ray >= 0:
		seen.rays[ray] = true
	seen.opacity = maxf(seen.opacity, opacity)

func write_row(file: FileAccess, seen: Seen, room: String, camera: String) -> void:
	var cells: PackedStringArray = seen.cells
	var name: String = app.catalogue.room_table.name_of(room).replace("\t", " ")
	var row := PackedStringArray([group_name(room), room, name, app.catalogue.field(room, "area", ""), camera, cells[0], cells[1], cells[2], cells[3],
		cells[4], cells[5], "%.2f" % seen.opacity, "%.2f" % (seen.rays.size() / float(BODY_HEIGHTS.size() * BODY_ACROSS.size())), cells[6]])
	file.store_line("\t".join(row))

func summarise(files: PackedStringArray, out: String, told: int = 40) -> void:
	causes.clear()
	for path: String in files:
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		if file == null:
			check(false, "Cannot read " + path)
			continue
		file.get_line()
		while not file.eof_reached():
			var row: PackedStringArray = file.get_line().split("\t")
			if row.size() != COLUMNS.size():
				continue
			var key: String = "\t".join(PackedStringArray([row[0], row[5], row[6], row[7], row[8], row[10], row[3]]))
			if not causes.has(key):
				causes[key] = Cause.new()
			var cause: Cause = causes[key]
			cause.rooms[row[1]] = true
			cause.views[row[1] + " " + row[4]] = true
			cause.share += row[12].to_float()
			cause.rows += 1
	var keys: Array[String] = causes.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return weight(a) > weight(b))
	var written: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	if written == null:
		check(false, "Cannot write " + out)
		return
	written.store_line("rooms\tviews\tmean_share\tgroup\tfault\tclass\tkind\towner\tpath\tarea\texample_rooms")
	var printed: int = 0
	for key: String in keys:
		var cause: Cause = causes[key]
		var line: String = "%d\t%d\t%.2f\t%s\t%s" % [cause.rooms.size(), cause.views.size(), cause.share / maxi(1, cause.rows), key,
			" ".join(PackedStringArray(cause.rooms.keys().slice(0, 5)))]
		written.store_line(line)
		if printed < told:
			print("CAUSE ", line.replace("\t", " | "))
			printed += 1
	if told > 0:
		print("CAUSES ", keys.size(), " summary ", out)

func weight(key: String) -> int:
	var cause: Cause = causes[key]
	return cause.rooms.size() * 100000 + cause.views.size()
