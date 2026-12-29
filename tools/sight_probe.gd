extends "res://tools/lib/tool_base.gd"

const SHOWN_METAS: Array[String] = ["rooms", "faded", "over_deck", "storey_cut_y", "storey_faded", "side_faded", "crown_owns", "over_shadow", "fades_over"]
const CASES: Array[Array] = [
	[64, "11543", 0.0, 40.0], [71, "11593", 0.0, 35.0], [73, "11599", 0.0, 35.0], [74, "11598", 0.0, 25.0], [84, "11596", 0.0, 40.0],
	[97, "3856", 0.0, 45.0], [98, "3864", 0.0, 40.0], [99, "17855", 0.0, 45.0], [101, "17857", 0.0, 45.0],
]

var app: MapExplorer
var lids: Dictionary[Node, String] = {}

func run() -> void:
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
	var only: PackedStringArray = _World.list("case")
	var play_size: float = app.rig.camera.size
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
	app.queue_free()
	await settle()
	end_test()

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
	var eye: Vector3 = camera.global_position + camera.global_basis.x * camera.h_offset + camera.global_basis.y * camera.v_offset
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
		var nearest: Dictionary = {}
		for name: String in targets:
			var hit: Dictionary = strike(piece, rays[name], targets[name])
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
		var hit: Dictionary = entry["hit"]
		describe(piece, hits, hit, eye, feet, scale)
	print("CASE report ", report, " pieces ", found.size())

func along_of(hit: Dictionary) -> float:
	var along: float = hit["along"]
	return along

func name_lids() -> void:
	lids.clear()
	name_roofs(app.window.roofing.roofs)
	for space: LocalSpaceRoot in app.window.local_spaces.space_roots.values():
		name_roofs(space.roofs)

func name_roofs(roofs: Dictionary[String, MapRoof]) -> void:
	for id: String in roofs:
		lids[roofs[id]] = id
		for piece: Variant in roofs[id].pieces:
			if is_instance_valid(piece):
				var held: Node = piece
				lids[held] = id

func strike(piece: GeometryInstance3D, from: Vector3, to: Vector3) -> Dictionary:
	if piece is MeshInstance3D:
		var single: MeshInstance3D = piece
		return strike_mesh(single.mesh, single.global_transform, from, to)
	var best: Dictionary = {}
	if piece is MultiMeshInstance3D:
		var batch: MultiMesh = (piece as MultiMeshInstance3D).multimesh
		if batch == null or batch.mesh == null:
			return best
		var shown: int = batch.instance_count if batch.visible_instance_count < 0 else mini(batch.visible_instance_count, batch.instance_count)
		for index: int in shown:
			var hit: Dictionary = strike_mesh(batch.mesh, piece.global_transform * batch.get_instance_transform(index), from, to)
			if not hit.is_empty() and (best.is_empty() or along_of(hit) < along_of(best)):
				best = hit
	return best

func strike_mesh(mesh: Mesh, placed: Transform3D, from: Vector3, to: Vector3) -> Dictionary:
	if mesh == null or mesh.get_surface_count() == 0 or is_zero_approx(placed.basis.determinant()):
		return {}
	var into: Transform3D = placed.affine_inverse()
	var start: Vector3 = into * from
	var end: Vector3 = into * to
	var boxed: Variant = mesh.get_aabb().intersects_segment(start, end)
	if boxed == null:
		return {}
	if GpuReadback.is_shown(mesh):
		var entered: Vector3 = boxed
		var at: Vector3 = placed * entered
		return {"at": at, "along": from.distance_to(at), "face": "box only"}
	var shape: TriangleMesh = GpuReadback.triangles(mesh)
	var hit: Dictionary = shape.intersect_segment(start, end)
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
	var opacity: float = 1.0
	var notes: Array[String] = []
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
	else:
		notes.append("no material" if material == null else material.get_class())
	var cutaway: Variant = piece.get_instance_shader_parameter("house_cutaway")
	if cutaway is bool and cutaway and reads_cutaway(material):
		var share: float = dither(at, eye, feet, scale)
		opacity *= share
		notes.append("house_cutaway on, pixels kept at hit %.2f" % share)
	opacity *= 1.0 - piece.transparency
	return "drawn %.2f (%s)" % [opacity, ", ".join(notes)]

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
