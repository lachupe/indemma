extends SceneTree


const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
## [label, path, height drawn in metres].
const CANDIDATES: Array[Array] = [
	["rustic A", "res://assets/props/meshy-rustic/Rustic_Bush_A.glb", 1.2],
	["rustic B", "res://assets/props/meshy-rustic/Rustic_Bush_B.glb", 1.2],
	["rustic C", "res://assets/props/meshy-rustic/Rustic_Bush_C.glb", 1.2],
	["rustic D", "res://assets/props/meshy-rustic/Rustic_Bush_D.glb", 1.2],
	["rustic E", "res://assets/props/meshy-rustic/Rustic_Bush_E.glb", 1.2],
	["rustic F", "res://assets/props/meshy-rustic/Rustic_Bush_F.glb", 1.2],
	["rustic Wide", "res://assets/props/meshy-rustic/Rustic_Bush_Wide.glb", 1.6],
	["rustic Double", "res://assets/props/meshy-rustic/Rustic_Bush_Double.glb", 1.6],
	["rustic Thorn Dry", "res://assets/props/meshy-rustic/Rustic_Thorn_Bush_Dry.glb", 1.5],
	["quat Bush_Flowers", "res://assets/nature/megakit-bushes/Bush_Common_Flowers.gltf", 0.0],
]
## NatureKit's bush roles at real heights (a free shrub at 0.6, 1.2 and 2 m), then the hedgerow's masses (HEDGE_MASSES, at a
## field hedge's 1.6-2 m), for --set=after; a role's mesh is as Barrier detail gives it (INDEMMA_BARRIER_DETAIL=light for
## the reduced copies).
const BUSH_ROLES: Array[Array] = [
	["bush_small", 0.6], ["bush", 1.2], ["plant", 1.2], ["bush_c", 1.2], ["bush_f", 1.2], ["bush_triangle", 1.2],
	["bush_large", 2.0], ["bush_double", 2.0], ["bush_flowering", 1.2], ["bush_dry", 1.1], ["bush_dry_b", 1.1], ["bush_thorn", 1.4],
	["scrub_low", 0.9], ["scrub_thorn", 0.9], ["hedge_oak", 1.8], ["hedge_round", 1.8], ["hedge_bramble", 1.8], ["tall_oak", 2.2],
]

var raw: bool = false
## --strip: one bush through its stages (FEAT.113, the one-bush check), [label, path, height, "own" or "pal", material file].
var strip: Array[Array] = []

func _initialize() -> void:
	OS.set_environment(KitLoad.ENV, "0")
	call_deferred("run")

func run() -> void:
	var out: String = HeadlessWorld.scratch()
	var which: String = "all"
	out = HeadlessWorld.argument("out", out)
	which = HeadlessWorld.argument("set", which)
	raw = raw or HeadlessWorld.flag("raw")
	# label|own or pal|path (res:// or a file outside the project, read as delivered)|a file whose material it takes
	for strips: String in HeadlessWorld.values("strip"):
		for spec: String in strips.split(";", false):
			var bits: PackedStringArray = spec.split("|")
			strip.append([bits[0], bits[2], 1.2, bits[1], bits[3] if bits.size() > 3 else ""])
	if HeadlessWorld.flag("lod"):
		await lod_probe()
		quit(0)
		return
	var pieces: String = HeadlessWorld.argument("levels", "")
	if not pieces.is_empty():
		for piece: String in pieces.split(",", false):
			await photograph(level_items(piece), "%s/bush-levels-%s.png" % [out, piece])
		quit(0)
		return
	var models: Array[Array] = []
	if not strip.is_empty():
		which = "strip"
		models = strip
	elif which == "after":
		for role: Array in BUSH_ROLES:
			if NatureKit.has(str(role[0])) or NatureKit.HEDGE_MASSES.has(str(role[0])):
				models.append([str(role[0]), "", float(role[1])])
	else:
		models.append_array(CANDIDATES)
	await lineup(models, "%s/bush-lineup-%s%s.png" % [out, which, "-raw" if raw else ""])
	quit(0)

## The model of an entry: a NatureKit role's mesh (no path), else the file's meshes merged as the kit merges them.
func mesh_of(entry: Array) -> Mesh:
	if str(entry[1]).is_empty():
		return NatureMeshes.hedge_mesh(str(entry[0])) if NatureKit.HEDGE_MASSES.has(str(entry[0])) else NatureMeshes.mesh(str(entry[0]))
	var found: Mesh = file_mesh(str(entry[1]))
	if found != null and entry.size() > 4 and not str(entry[4]).is_empty():
		var source: Mesh = NatureMeshes.mesh(str(entry[4]).trim_prefix("role:")) if str(entry[4]).begins_with("role:") else file_mesh(str(entry[4]))
		if source != null:
			found = found.duplicate()
			found.surface_set_material(0, source.surface_get_material(0))
	return found

const LEVELS_HEIGHT: float = 1.4

func level_items(piece: String) -> Array[Array]:
	var items: Array[Array] = []
	var mesh: Mesh = NatureMeshes.mesh(piece)
	var whole: Array = mesh.get_meta(GpuReadback.WHOLE)
	var keys: Array = (whole[0] as Dictionary).keys()
	keys.sort()
	var scale: float = LEVELS_HEIGHT / mesh.get_aabb().size.y
	print("LEVELS %s | keys %s | pixels high at the switch %s" % [piece, str(keys),
		str(keys.map(func(key: float) -> float: return snappedf(mesh.get_aabb().size.y / key, 0.1)))])
	for level: int in range(keys.size() + 1):
		var made := ArrayMesh.new()
		for surface: int in range(mesh.get_surface_count()):
			var arrays: Array = mesh.surface_get_arrays(surface)
			if level > 0:
				arrays[Mesh.ARRAY_INDEX] = (whole[surface] as Dictionary)[keys[level - 1]]
			made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			made.surface_set_material(surface, mesh.surface_get_material(surface))
		for turn: float in [0.0, 180.0]:
			items.append([["%s level %d%s" % [piece, level, "" if turn == 0.0 else " turned"], "", LEVELS_HEIGHT], made, scale, triangles(made), [], turn])
	return items

## A model file's meshes merged: a project file as imported, one outside the project read as delivered (GLTFDocument).
func file_mesh(path: String) -> Mesh:
	var node: Node3D = null
	if path.begins_with("res://"):
		var scene: PackedScene = load(path)
		if scene == null:
			return null
		node = scene.instantiate()
	else:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_file(path, state) != OK:
			return null
		node = document.generate_scene(state)
	var found: Mesh = NatureMeshes.merged_mesh(node)
	node.free()
	return found

static func triangles(mesh: Mesh) -> int:
	var count: int = 0
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(surface)
		var order: Variant = arrays[Mesh.ARRAY_INDEX]
		count += (order as PackedInt32Array).size() / 3 if order != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return count

## The triangles of each import LOD of surface 0, as the renderer holds them (none headless).
static func lod_triangles(mesh: Mesh) -> Array[int]:
	var found: Array[int] = []
	var surface: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
	var vertices: int = int(surface.get("vertex_count", 0))
	for lod: Dictionary in surface.get("lods", []):
		var bytes: PackedByteArray = lod.get("index_data", PackedByteArray())
		found.append(bytes.size() / (2 if vertices <= 65535 else 4) / 3)
	return found

## Each model's facts printed (LINEUP), then the models in rows of ROW, a picture a row: `path` with -1, -2 ... before .png.
const ROW: int = 6

func lineup(models: Array[Array], path: String) -> void:
	var items: Array[Array] = []
	for entry: Array in models:
		var mesh: Mesh = mesh_of(entry)
		if mesh == null:
			print("LINEUP %s missing" % entry[0])
			continue
		var bounds: AABB = mesh.get_aabb()
		var height: float = float(entry[2])
		var scale: float = height / bounds.size.y if height > 0.0 and bounds.size.y > 0.0 else 1.0
		var tris: int = triangles(mesh)
		var lods: Array[int] = lod_triangles(mesh)
		print("LINEUP %s | tris %d | lods %s | native %.3f x %.3f x %.3f | drawn %.2f m high, %.2f wide, %.2f deep | surfaces %d" % [
			entry[0], tris, str(lods), bounds.size.x, bounds.size.y, bounds.size.z, bounds.size.y * scale,
			bounds.size.x * scale, bounds.size.z * scale, mesh.get_surface_count()])
		items.append([entry, mesh, scale, tris, lods])
	for start: int in range(0, items.size(), ROW):
		await photograph(items.slice(start, start + ROW), path.replace(".png", "-%d.png" % (start / ROW + 1)))

func photograph(items: Array, path: String) -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -35.0, 0.0)
	sun.light_energy = 1.0
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.62, 0.66, 0.68)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.72, 0.74, 0.72)
	world.environment.ambient_light_energy = 0.55
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	stage.add_child(world)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200.0, 60.0)
	ground.mesh = plane
	ground.material_override = MaterialLibrary.standard(Color("6d6a55"))
	stage.add_child(ground)
	var gap: float = 0.4
	var x: float = 0.0
	var tallest: float = 1.7
	for item: Array in items:
		var mesh: Mesh = item[1]
		var scale: float = item[2]
		var bounds: AABB = mesh.get_aabb()
		var width: float = bounds.size.x * scale
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.scale = Vector3.ONE * scale
		x += width * 0.5
		node.rotation_degrees.y = item[5] if item.size() > 5 else 0.0
		node.position = Vector3(x, 0.0, 0.0) - node.basis * Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
		var entry_mode: String = str((item[0] as Array)[3]) if (item[0] as Array).size() > 3 else ""
		if not raw and entry_mode != "own":
			for surface: int in range(mesh.get_surface_count()):
				var source := mesh.surface_get_material(surface) as StandardMaterial3D
				node.set_surface_override_material(surface, Palette.shade(source, Palette.COUNTRY))
		stage.add_child(node)
		tallest = maxf(tallest, bounds.size.y * scale)
		var label := Label3D.new()
		var entry: Array = item[0]
		label.text = "%s\n%d tris%s\n%.2f m high, %.1f wide" % [entry[0], item[3], "" if (item[4] as Array).is_empty() else \
			" (lod " + "/".join((item[4] as Array).slice(0, 3).map(func(n: int) -> String: return str(n))) + ")",
			bounds.size.y * scale, maxf(bounds.size.x, bounds.size.z) * scale]
		label.pixel_size = 0.002
		label.font_size = 48
		label.position = Vector3(x, -0.12, maxf(bounds.size.z * scale * 0.5, 0.3) + 0.6)
		label.rotation_degrees = Vector3(-20.0, 0.0, 0.0)
		label.modulate = Color(0.06, 0.06, 0.06)
		label.outline_size = 0
		label.no_depth_test = true
		stage.add_child(label)
		x += width * 0.5 + gap
	var man := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.height = 1.7
	capsule.radius = 0.2
	man.mesh = capsule
	man.material_override = MaterialLibrary.standard(Color("8a5a44"))
	man.position = Vector3(-0.5, 0.85, 0.0)
	stage.add_child(man)
	var span: float = x + 0.7
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.far = 400.0
	stage.add_child(camera)
	var half_v: float = tan(deg_to_rad(camera.fov * 0.5))
	var back: float = maxf((span * 0.5) / (half_v * 1920.0 / 1080.0), (tallest + 0.8) / (half_v * 2.0)) * 1.08
	var middle: float = span * 0.5 - 0.9
	camera.position = Vector3(middle, 1.6, back)
	camera.look_at(Vector3(middle, tallest * 0.4, 0.0))
	camera.current = true
	for _frame: int in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("wrote " + path)
	stage.queue_free()
	await process_frame

## One bush 1.2 m high, the camera backing away from it: the triangles the renderer drew at each distance.
func lod_probe() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var mesh: Mesh = NatureMeshes.mesh("plant")
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.scale = Vector3.ONE * NatureKit.scale_for("plant", 1.2)
	node.material_override = Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, Palette.COUNTRY)
	stage.add_child(node)
	var camera := Camera3D.new()
	camera.fov = 50.0
	camera.far = 1000.0
	stage.add_child(camera)
	camera.current = true
	for distance: float in [2.0, 5.0, 10.0, 15.0, 20.0, 30.0, 45.0, 70.0, 100.0]:
		camera.position = Vector3(0.0, 1.6, distance)
		camera.look_at(Vector3(0.0, 0.6, 0.0))
		for _frame: int in range(4):
			await process_frame
		var drawn: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		print("LOD %.0f m %d triangles" % [distance, drawn])
	stage.queue_free()
