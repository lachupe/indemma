# tier: map
extends "res://tests/test_support.gd"
# Tangents (FIX.224): no surface the world or the shader warm-up draws asks for tangents its mesh lacks. Forward Mobile and Forward+
# warn "Attempting to use a shader that requires tangents with a mesh that doesn't contain tangents" for each such
# surface as it is drawn, in bursts throughout play, and the headless renderer says nothing; so this walks the tree.
#
# A surface needs tangents when its material (override, surface override, the mesh's own, the overlay, and each one's
# next pass) is a BaseMaterial3D with a normal map, a height map, anisotropy or a bent normal map, or a ShaderMaterial
# whose code reads TANGENT, BINORMAL or ANISOTROPY(_FLOW) or writes NORMAL_MAP or BENT_NORMAL_MAP, and does not write
# TANGENT or BINORMAL itself (the renderer's own test). It has them when its format carries ARRAY_FORMAT_TANGENT; the
# RenderingServer adds that bit to every surface given normals, so in practice the faults are surfaces built without
# normals (lines, flat quads, vertex-only arrays) under a normal-mapped material: give them normals, or a material
# without the normal map. Imported models keep ensure_tangents on.
#
# The warm-up (ShaderWarmup.twins()) is held to the same rule over a made-up set and the shipped list: its kinds of a
# material met on no piece were the warnings of every start (FIX.118's three; six or seven on the user's 2026-10-16
# starts, before the map loaded).
#
# Without --map, made-up checks of the finder and the warm-up's checks only. With it the explorer loads the map and is walked at the start,
# at the Dwarven Halls of the Blue Mountains (outside at the Marble Staircase, inside at the Entrance Hall) and at
# Mithnaur's Vast Cavern (FEAT.29's place).
#
#   ./run.sh --headless --script tests/tangents_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")

## Where the world is walked after the start: the Dwarven Halls outside and in, and the cavern.
const VISITS: Array[String] = ["86", "77", "8148", "8150"]

var failed: bool = false
var app: Node3D
## Surfaces looked at by the last faults_under(), and of them those whose material asks for tangents.
static var walked: int = 0
static var mapped: int = 0

func run() -> void:
	made_up()
	if not Array(OS.get_cmdline_user_args()).any(func(word: String) -> bool: return word.begins_with("--map=")):
		print("Tangents: made-up checks done; no --map, so the real map's are skipped")
		end_test(1 if failed else 0)
		return
	await real_map()
	end_test(1 if failed else 0)

## The faulty surfaces under a node: "what built it | mesh | material" -> count.
static func faults_under(top: Node) -> Dictionary[String, int]:
	var faults: Dictionary[String, int] = {}
	walked = 0
	mapped = 0
	var stack: Array[Node] = [top]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children(true))
		if node is MapRoomView and (node as MapRoomView).is_visible_in_tree():
			for batch: DrawnBatch in (node as MapRoomView).dressing.batches:
				_look_at(batch.mesh, batch.material, batch.overlay, node, faults)
		if not (node is GeometryInstance3D) or not (node as GeometryInstance3D).visible:
			continue
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
			mesh = (node as MultiMeshInstance3D).multimesh.mesh
		var geometry := node as GeometryInstance3D
		_look_at(mesh, geometry.material_override, geometry.material_overlay, node, faults)
	return faults

static func _look_at(mesh: Mesh, override: Material, overlay: Material, node: Node, faults: Dictionary[String, int]) -> void:
	if mesh == null or mesh is PrimitiveMesh:
		return
	for surface: int in range(mesh.get_surface_count()):
		walked += 1
		var materials: Array[Material] = [override, overlay]
		if override == null:
			var own: Material = (node as MeshInstance3D).get_surface_override_material(surface) if node is MeshInstance3D else null
			materials.append(own if own != null else mesh.surface_get_material(surface))
		if not materials.any(func(material: Material) -> bool: return ShaderWarmup.needs_tangents(material)):
			continue
		mapped += 1
		if _format_of(mesh, surface) & Mesh.ARRAY_FORMAT_TANGENT:
			continue
		for material: Material in materials:
			if ShaderWarmup.needs_tangents(material):
				var key: String = "%s | %s | %s" % [_builder(node), _named(mesh), _named(material)]
				faults[key] = faults.get(key, 0) + 1
				break

## A surface's format: ArrayMesh and ImmediateMesh say it; any other mesh by the arrays it gives.
static func _format_of(mesh: Mesh, surface: int) -> int:
	if mesh.has_method("surface_get_format"):
		return mesh.call("surface_get_format", surface)
	var arrays: Array = mesh.surface_get_arrays(surface)
	return Mesh.ARRAY_FORMAT_TANGENT if arrays.size() > Mesh.ARRAY_NORMAL and arrays[Mesh.ARRAY_NORMAL] != null else 0

## The nearest scripted node above (or at) a node, with its own name: what built it.
static func _builder(node: Node) -> String:
	var at: Node = node
	while at != null and at.get_script() == null:
		at = at.get_parent()
	var script: Script = at.get_script() if at != null else null
	return "%s (%s)" % [script.resource_path.get_file() if script != null else "?", node.name]

static func _named(resource: Resource) -> String:
	if resource == null:
		return "-"
	if not resource.resource_path.is_empty():
		return resource.resource_path
	return "%s %s" % [resource.get_class(), resource.resource_name]

## The finder itself, on made-up meshes.
func made_up() -> void:
	var normal_mapped := StandardMaterial3D.new()
	normal_mapped.normal_enabled = true
	check(ShaderWarmup.needs_tangents(normal_mapped) and not ShaderWarmup.needs_tangents(StandardMaterial3D.new()), "A normal map asks for tangents, a plain material does not")
	var behind := StandardMaterial3D.new()
	behind.next_pass = normal_mapped
	check(ShaderWarmup.needs_tangents(behind), "A normal-mapped next pass asks for tangents")
	var shaded := ShaderMaterial.new()
	shaded.shader = Shader.new()
	shaded.shader.code = "shader_type spatial;\n// NORMAL_MAP is not used\nvoid fragment() { ALBEDO = vec3(1.0); }\n"
	check(not ShaderWarmup.needs_tangents(shaded), "A shader naming NORMAL_MAP only in a comment does not")
	shaded.shader.code = "shader_type spatial;\nvoid fragment() { NORMAL_MAP = vec3(0.5, 0.5, 1.0); }\n"
	check(ShaderWarmup.needs_tangents(shaded), "A shader writing NORMAL_MAP does")
	shaded.shader.code = "shader_type spatial;\nvoid vertex() { TANGENT = vec3(1.0, 0.0, 0.0); }\nvoid fragment() { NORMAL_MAP = vec3(0.5, 0.5, 1.0); }\n"
	check(not ShaderWarmup.needs_tangents(shaded), "A shader writing its own TANGENT does not")
	# Without normals a surface has no tangents; with them the RenderingServer always adds the bit.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.FORWARD]:
		tool.add_vertex(corner)
	var bare: ArrayMesh = tool.commit()
	tool.clear()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.FORWARD]:
		tool.set_normal(Vector3.UP)
		tool.add_vertex(corner)
	var tangent: ArrayMesh = tool.commit()
	check(not (bare.surface_get_format(0) & Mesh.ARRAY_FORMAT_TANGENT) and tangent.surface_get_format(0) & Mesh.ARRAY_FORMAT_TANGENT,
		"A surface without normals lacks the tangent bit, one with normals has it")
	var holder := Node3D.new()
	for mesh: ArrayMesh in [bare, tangent]:
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.material_override = normal_mapped
		holder.add_child(piece)
	var plain := MeshInstance3D.new()
	plain.mesh = bare
	plain.material_override = StandardMaterial3D.new()
	holder.add_child(plain)
	var faults: Dictionary[String, int] = faults_under(holder)
	check(faults.size() == 1 and faults.values()[0] == 1, "Of a bare, a normal and a plain piece only the bare normal-mapped one is a fault: %s" % faults)
	holder.free()
	var detailed := StandardMaterial3D.new()
	detailed.detail_enabled = true
	var flat := StandardMaterial3D.new()
	flat.normal_enabled = true
	flat.uv1_triplanar = true
	check(ShaderWarmup.needs_tangents(detailed) and not ShaderWarmup.needs_tangents(flat), "A detail texture asks for tangents; a triplanar normal map makes its own")
	var mapped_id: String = ShaderWarmup.STD + MaterialLibrary.shader_key(normal_mapped)
	check(ShaderWarmup.id_needs_tangents(mapped_id) and not ShaderWarmup.id_needs_tangents(ShaderWarmup.STD + MaterialLibrary.shader_key(StandardMaterial3D.new()))
		and not ShaderWarmup.id_needs_tangents(ShaderWarmup.STD + MaterialLibrary.shader_key(flat)), "and the same by a plain material's id")
	warm_up_made_up(mapped_id)
	warm_up_shipped()
	fade_twins()

## The see-through twins a fade swaps in while a wall, lid or mound stands in the way (Chamber.translucent_copy(),
## Palette.faded(), MaterialLibrary.see_through()) ask the mesh for nothing the material they replace did not: the walk
## above sees only the opaque materials, and the palette's twin goes onto any shader's pieces (a barrow's mound drawn in
## the ground's shader, a chamber piece of another shader). palette_fade wrote NORMAL_MAP, and the user's play logs
## had "palette_fade.gdshader requires tangents with a mesh that doesn't contain tangents" as walls and lids faded.
func fade_twins() -> void:
	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.5, 0.5, 1.0))
	var bumped := StandardMaterial3D.new()
	bumped.albedo_texture = ImageTexture.create_from_image(image)
	bumped.normal_enabled = true
	bumped.normal_texture = ImageTexture.create_from_image(image)
	var palette_mapped: ShaderMaterial = Palette.shade(bumped, Color.WHITE)
	check(bool(palette_mapped.get_shader_parameter("use_normal_map")), "The made-up palette material carries a normal map")
	var ground := ShaderMaterial.new()
	ground.shader = MapTerrain.GROUND_SHADER
	var normal_mapped := StandardMaterial3D.new()
	normal_mapped.normal_enabled = true
	var opaque: Array[Material] = [Palette.shade(null, Color.WHITE), palette_mapped, ground, StandardMaterial3D.new(), normal_mapped]
	for material: Material in opaque:
		var twin: Material = Chamber.translucent_copy(material)
		check(twin != null and (not ShaderWarmup.needs_tangents(twin) or ShaderWarmup.needs_tangents(material)),
			"The fade's twin of %s asks for no tangents the material itself does not" % _named(material))
		if material is ShaderMaterial:
			check(not ShaderWarmup.needs_tangents(Palette.faded(material as ShaderMaterial)),
				"The palette's see-through twin of %s asks for no tangents at all: it goes onto any shader's pieces" % _named(material))

## The warm-up's own set (ShaderWarmup.twins()): a material met on no piece (a kept tinted copy of a model's) is drawn on
## the commonest formats of the plain kinds; where it asks for tangents only on those that carry them. The game's
## warnings at each start came from here: the third commonest format was a bare triangle (vertex only).
func warm_up_made_up(mapped_id: String) -> void:
	var plain_id: String = ShaderWarmup.STD + MaterialLibrary.shader_key(StandardMaterial3D.new())
	var bare: int = Mesh.ARRAY_FORMAT_VERTEX
	var lit: int = Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_TEX_UV
	var warmup := ShaderWarmup.new()
	warmup.kinds.clear()
	for format: int in [bare, bare, bare, lit]:
		warmup.kinds.append({"m": plain_id, "f": format, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false})
	warmup.kinds.append({"m": mapped_id, "f": ShaderWarmup.ANY_FORMAT, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false})
	var placed: Array = warmup.twins().filter(func(kind: Dictionary) -> bool: return kind["m"] == mapped_id).map(func(kind: Dictionary) -> int: return int(kind["f"]))
	check(placed == [lit], "A normal-mapped material met on no piece goes on the plain formats with tangents only, not the commoner bare one: %s" % [placed])
	warmup.free()

## The shipped list (data/render/warm_kinds.json) and its twins: no kind asks for tangents on a format without them.
func warm_up_shipped() -> void:
	var warmup := ShaderWarmup.new()
	warmup.read_kinds()
	var all: Array[Dictionary] = warmup.kinds.duplicate()
	all.append_array(warmup.twins())
	var wrong: Array[String] = []
	for kind: Dictionary in all:
		var format: int = int(kind["f"])
		if format != ShaderWarmup.ANY_FORMAT and not (format & Mesh.ARRAY_FORMAT_TANGENT) and ShaderWarmup.id_needs_tangents(str(kind["m"])):
			wrong.append("%s on %d" % [str(kind["m"]).left(60), format])
	check(warmup.shipped_count > 0 and wrong.is_empty(), "The shipped warm-up set (%d kinds and twins) draws nothing that asks for tangents without them: %s" % [all.size(), wrong])
	warmup.free()

## The world at the start and at each visit.
func real_map() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(MapSource.require(), MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	check(app.catalogue != null, "The explorer loaded the map")
	if app.catalogue == null:
		return
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	var all: Dictionary[String, int] = {}
	report("the start", all)
	for id: String in VISITS:
		if not app.catalogue.rooms.has(id):
			check(false, "Room %s is on the map" % id)
			continue
		app.navigator.request_room(id, true)
		check(await await_frames_until(func() -> bool: return app.window.drawn_whole()), "The window round %s is drawn whole" % id)
		for _i: int in range(5):
			await process_frame
		report("room %s" % id, all)
	var lines: Array[String] = []
	for key: String in all:
		lines.append("  %d  %s" % [all[key], key])
	lines.sort()
	check(all.is_empty(), "Surfaces need tangents their mesh lacks (count | built by | mesh | material):\n%s" % "\n".join(lines))
	print("Tangents: %d kinds of faulty surface over the start and %d visits" % [all.size(), VISITS.size()])

func report(where: String, all: Dictionary[String, int]) -> void:
	var faults: Dictionary[String, int] = faults_under(app)
	var total: int = 0
	for key: String in faults:
		total += faults[key]
		all[key] = maxi(all.get(key, 0), faults[key])
	print("Tangents at %s: %d surfaces, %d of them asking for tangents, %d faulty in %d kinds" % [where, walked, mapped, total, faults.size()])
	check(walked > 100, "The walk at %s looked at the world's surfaces (%d)" % [where, walked])
